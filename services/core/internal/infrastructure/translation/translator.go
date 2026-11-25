package translation

import (
	"strings"
	"sync"

	"github.com/go-playground/locales/en"
	"github.com/go-playground/locales/fa"
	ut "github.com/go-playground/universal-translator"
)

var (
	uni     *ut.UniversalTranslator
	transFa ut.Translator
	transEn ut.Translator
	once    sync.Once
)

// InitTranslator initializes the universal translator with Persian as default and English supported.
func InitTranslator() {
	once.Do(func() {
		faLocale := fa.New()
		enLocale := en.New()

		uni = ut.New(faLocale, faLocale, enLocale)

		var found bool
		transFa, found = uni.GetTranslator("fa")
		if !found {
			transFa, _ = uni.GetTranslator(faLocale.Locale())
		}
		registerFaTranslations(transFa)

		transEn, found = uni.GetTranslator("en")
		if !found {
			transEn, _ = uni.GetTranslator(enLocale.Locale())
		}
		registerEnTranslations(transEn)
	})
}

// GetUniversalTranslator returns the singleton universal translator.
func GetUniversalTranslator() *ut.UniversalTranslator {
	InitTranslator()
	return uni
}

// ResolveTranslator resolves the appropriate translator for an Accept-Language string.
// Supported languages are "fa" and "en". Defaults to Persian ("fa").
func ResolveTranslator(acceptLanguage string) ut.Translator {
	InitTranslator()

	acceptLanguage = strings.TrimSpace(acceptLanguage)
	if acceptLanguage == "" {
		return transFa
	}

	// Parse comma-separated language tags (e.g. "fa-IR,fa;q=0.9,en;q=0.8")
	tags := strings.Split(acceptLanguage, ",")
	for _, tag := range tags {
		lang := strings.TrimSpace(tag)
		// Strip quality value (e.g. ";q=0.9")
		if idx := strings.Index(lang, ";"); idx != -1 {
			lang = strings.TrimSpace(lang[:idx])
		}
		// Extract primary language tag (e.g. "fa" from "fa-IR")
		primary := lang
		if idx := strings.Index(lang, "-"); idx != -1 {
			primary = lang[:idx]
		}
		primary = strings.ToLower(primary)

		if primary == "fa" {
			return transFa
		}
		if primary == "en" {
			return transEn
		}
	}

	// Missing, unsupported (e.g. "de"), or malformed -> fallback to Persian (default)
	return transFa
}

// Translate translates a key using the given translator.
// If the key is not found, it returns the key itself as a fallback.
func Translate(t ut.Translator, key string, params ...string) string {
	if t == nil {
		InitTranslator()
		t = transFa
	}
	res, err := t.T(key, params...)
	if err != nil || res == "" {
		return key
	}
	return res
}
