package middleware

import (
	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/translation"
)

// Localization returns middleware that resolves Accept-Language and injects the translator.
func Localization() gin.HandlerFunc {
	return func(c *gin.Context) {
		acceptLanguage := c.GetHeader("Accept-Language")
		trans := translation.ResolveTranslator(acceptLanguage)

		c.Set("translator", trans)
		c.Header("Content-Language", trans.Locale())

		c.Next()
	}
}
