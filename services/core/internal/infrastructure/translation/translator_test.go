package translation_test

import (
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/translation"
)

func TestTranslator(t *testing.T) {
	t.Run("Default is Persian", func(t *testing.T) {
		trans := translation.ResolveTranslator("")
		title := translation.Translate(trans, "validation-failed")
		if title != "خطای اعتبارسنجی مقادیر ورودی" {
			t.Errorf("expected Persian title, got %q", title)
		}
	})

	t.Run("English supported", func(t *testing.T) {
		trans := translation.ResolveTranslator("en-US,en;q=0.9")
		title := translation.Translate(trans, "validation-failed")
		if title != "Input Validation Failed" {
			t.Errorf("expected English title, got %q", title)
		}
	})

	t.Run("Fallback to Persian on unsupported language", func(t *testing.T) {
		trans := translation.ResolveTranslator("de-DE,de;q=0.9")
		title := translation.Translate(trans, "validation-failed")
		if title != "خطای اعتبارسنجی مقادیر ورودی" {
			t.Errorf("expected Persian title fallback for German, got %q", title)
		}
	})

	t.Run("Fallback to Persian on malformed header", func(t *testing.T) {
		trans := translation.ResolveTranslator(";;;;invalid")
		title := translation.Translate(trans, "internal-error")
		if title != "خطای غیرمنتظره در سرور رخ داده است." {
			t.Errorf("expected Persian title fallback, got %q", title)
		}
	})

	t.Run("Money errors translated", func(t *testing.T) {
		faTrans := translation.ResolveTranslator("fa")
		enTrans := translation.ResolveTranslator("en")

		if translation.Translate(faTrans, "money_overflow") != "سرریز محاسبات پولی رخ داده است." {
			t.Errorf("unexpected translation for money_overflow in fa")
		}
		if translation.Translate(enTrans, "money_overflow") != "Monetary arithmetic overflow." {
			t.Errorf("unexpected translation for money_overflow in en")
		}
	})

	t.Run("oneof and slice-aware min/max translated", func(t *testing.T) {
		faTrans := translation.ResolveTranslator("fa")
		enTrans := translation.ResolveTranslator("en")

		if got := translation.Translate(faTrans, "oneof", "currency", "IRR USD"); got == "oneof" {
			t.Errorf("missing fa translation for oneof: %q", got)
		}
		if got := translation.Translate(enTrans, "oneof", "currency", "IRR USD"); got == "oneof" {
			t.Errorf("missing en translation for oneof: %q", got)
		}
		if got := translation.Translate(faTrans, "min-items", "ratios", "1"); got == "min-items" {
			t.Errorf("missing fa translation for min-items: %q", got)
		}
		if got := translation.Translate(enTrans, "min-items", "ratios", "1"); got == "min-items" {
			t.Errorf("missing en translation for min-items: %q", got)
		}
		if got := translation.Translate(faTrans, "max-items", "ratios", "10"); got == "max-items" {
			t.Errorf("missing fa translation for max-items: %q", got)
		}
		if got := translation.Translate(enTrans, "max-items", "ratios", "10"); got == "max-items" {
			t.Errorf("missing en translation for max-items: %q", got)
		}
	})
}
