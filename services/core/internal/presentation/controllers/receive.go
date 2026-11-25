package controllers

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"reflect"
	"strings"
	"sync"

	"github.com/gin-gonic/gin"
	"github.com/go-playground/validator/v10"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/translation"
)

var (
	validate     *validator.Validate
	validateOnce sync.Once
)

func getValidator() *validator.Validate {
	validateOnce.Do(func() {
		validate = validator.New()
		// Register custom JSON tag name resolution so errors show JSON field names
		validate.RegisterTagNameFunc(func(fld reflect.StructField) string {
			name := strings.SplitN(fld.Tag.Get("json"), ",", 2)[0]
			if name == "-" {
				return ""
			}
			if name == "" {
				name = strings.SplitN(fld.Tag.Get("form"), ",", 2)[0]
			}
			if name == "" {
				name = strings.SplitN(fld.Tag.Get("uri"), ",", 2)[0]
			}
			return name
		})
	})
	return validate
}

// Receive binds JSON (with unknown fields disallowed), URI parameters, and query parameters
// into a struct of type T, validates it, and panics with *exceptions.ValidationError on failure.
func Receive[T any](c *gin.Context) T {
	var target T

	// 1. Bind JSON body if present
	if c.Request.Body != nil && c.Request.ContentLength != 0 {
		bodyBytes, err := io.ReadAll(c.Request.Body)
		if err != nil {
			var maxBytesErr *http.MaxBytesError
			if errors.As(err, &maxBytesErr) {
				panic(maxBytesErr)
			}
			panic(exceptions.NewValidationError("failed to read request body", exceptions.InvalidParam{
				Name:   "body",
				Reason: "request body could not be read",
			}))
		}
		// Reset body for downstream middleware or tests
		c.Request.Body = io.NopCloser(bytes.NewBuffer(bodyBytes))

		if len(bytes.TrimSpace(bodyBytes)) > 0 {
			decoder := json.NewDecoder(bytes.NewReader(bodyBytes))
			decoder.DisallowUnknownFields()

			if err := decoder.Decode(&target); err != nil {
				reason := err.Error()
				name := "body"
				// Extract offending field name if unknown field error
				if strings.Contains(reason, "unknown field") {
					parts := strings.Split(reason, `"`)
					if len(parts) >= 2 {
						name = parts[1]
						reason = fmt.Sprintf("unknown field %q is not allowed", name)
					}
				}
				panic(exceptions.NewValidationError("invalid request body", exceptions.InvalidParam{
					Name:   name,
					Reason: reason,
				}))
			}

			if err := decoder.Decode(&struct{}{}); err != io.EOF {
				panic(exceptions.NewValidationError("invalid request body", exceptions.InvalidParam{
					Name:   "body",
					Reason: "trailing data after JSON value is not allowed",
				}))
			}
		}
	}

	// 2. Bind URI parameters
	if err := c.ShouldBindUri(&target); err != nil {
		panic(exceptions.NewValidationError("invalid URI parameters", exceptions.InvalidParam{
			Name:   "uri",
			Reason: err.Error(),
		}))
	}

	// 3. Bind Query parameters
	if err := c.ShouldBindQuery(&target); err != nil {
		panic(exceptions.NewValidationError("invalid query parameters", exceptions.InvalidParam{
			Name:   "query",
			Reason: err.Error(),
		}))
	}

	// 4. Validate struct fields
	v := getValidator()
	if err := v.Struct(target); err != nil {
		var invalidParams []exceptions.InvalidParam
		trans := GetTranslator(c)

		if valErrs, ok := err.(validator.ValidationErrors); ok {
			for _, fe := range valErrs {
				fieldName := fe.Field()
				// Build JSON path if namespace exists
				ns := fe.Namespace()
				if idx := strings.Index(ns, "."); idx != -1 {
					fieldName = strings.ToLower(ns[idx+1:])
				}

				tag := fe.Tag()
				param := fe.Param()
				transKey := tag
				if tag == "min" || tag == "max" {
					switch fe.Kind() {
					case reflect.Slice, reflect.Array, reflect.Map:
						transKey = tag + "-items"
					case reflect.Int, reflect.Int8, reflect.Int16, reflect.Int32, reflect.Int64,
						reflect.Uint, reflect.Uint8, reflect.Uint16, reflect.Uint32, reflect.Uint64,
						reflect.Float32, reflect.Float64:
						transKey = tag + "-numeric"
					}
				}

				reason := translation.Translate(trans, transKey, fieldName, param)
				if reason == transKey {
					reason = fmt.Sprintf("field %s failed validation for %s", fieldName, tag)
				}

				invalidParams = append(invalidParams, exceptions.InvalidParam{
					Name:   fieldName,
					Reason: reason,
				})
			}
		} else {
			invalidParams = append(invalidParams, exceptions.InvalidParam{
				Name:   "request",
				Reason: err.Error(),
			})
		}

		panic(exceptions.NewValidationError("", invalidParams...))
	}

	return target
}
