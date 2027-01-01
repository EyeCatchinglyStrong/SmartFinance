package translation

import ut "github.com/go-playground/universal-translator"

// registerFaTranslations registers Persian translations for validation tags and problem messages.
func registerFaTranslations(trans ut.Translator) {
	messages := map[string]string{
		"validation-failed":          "خطای اعتبارسنجی مقادیر ورودی",
		"validation-failed-detail":   "یک یا چند فیلد ارسالی معتبر نیست.",
		"not-found":                  "منبع مورد نظر یافت نشد",
		"not-found-detail":           "منبع درخواستی در سرور پیدا نشد.",
		"conflict":                   "تداخل در وضعیت منبع",
		"conflict-detail":            "عملیات به دلیل تداخل با وضعیت فعلی منبع قابل انجام نیست.",
		"unauthorized":               "نشست شما معتبر نیست یا منقضی شده است",
		"unauthorized-detail":        "برای دسترسی به این منبع باید احراز هویت شوید.",
		"forbidden":                  "دسترسی به این بخش مجاز نیست",
		"forbidden-detail":           "شما مجوز لازم برای انجام این عملیات را ندارید.",
		"method-not-allowed":         "متد ارسالی برای این مسیر مجاز نیست",
		"method-not-allowed-detail":  "متد HTTP استفاده شده برای این مسیر پشتیبانی نمی‌شود.",
		"internal-error":             "خطای غیرمنتظره در سرور رخ داده است.",
		"internal-error-detail":      "خطای داخلی سرور رخ داده است. لطفاً بعداً تلاش کنید.",
		"rate-limited":               "تعداد درخواست‌ها زیاد است",
		"rate-limited-detail":        "لطفاً کمی صبر کرده و سپس دوباره تلاش کنید.",
		"service-unavailable":        "سرویس موقتاً در دسترس نیست",
		"service-unavailable-detail": "سرویس‌های ارائه‌دهنده خارجی موقتاً در دسترس نیستند. لطفاً بعداً دوباره تلاش کنید.",
		"search-unavailable":         "جستجوی هوشمند موقتاً در دسترس نیست",
		"search-unavailable-detail":  "فعلاً می‌توانید با متن تراکنش‌ها جستجو کنید.",

		// Auth & OTP problem slugs (005/T009)
		"captcha-required":                 "نیاز به تأیید امنیتی",
		"captcha-required-detail":          "لطفاً چالش امنیتی را تکمیل کرده و دوباره تلاش کنید.",
		"captcha-invalid":                  "چالش امنیتی نامعتبر است",
		"captcha-invalid-detail":           "پاسخ چالش امنیتی نادرست یا منقضی شده است.",
		"otp-invalid":                      "کد واردشده درست نیست",
		"otp-invalid-detail":               "کد تأیید واردشده نادرست است.",
		"otp-expired":                      "کد تأیید منقضی شده است",
		"otp-expired-detail":               "کد تأیید منقضی یا ابطال شده است. لطفاً کد جدید دریافت کنید.",
		"otp-delivery-unavailable":         "ارسال کد موقتاً ممکن نیست",
		"otp-delivery-unavailable-detail":  "در حال حاضر امکان ارسال کد از این مسیر وجود ندارد. لطفاً کانال جایگزین را امتحان کنید.",
		"device-already-registered":        "دستگاه قبلاً ثبت شده است",
		"device-already-registered-detail": "کلید عمومی این دستگاه قبلاً ثبت شده است.",
		"nonce-invalid":                    "توکن ثبت دستگاه نامعتبر است",
		"nonce-invalid-detail":             "مقدار nonce ثبت دستگاه نامعتبر یا منقضی شده است.",

		// Money errors
		"money_non_integer":        "مبلغ باید عدد صحیح به ریال باشد.",
		"money_currency_mismatch":  "واحد پول تطابق ندارد.",
		"money_overflow":           "سرریز محاسبات پولی رخ داده است.",
		"money_invalid_allocation": "نسبت‌های تسهیم نامعتبر است.",
		"money_invalid_currency":   "واحد پول نامعتبر است.",

		// Validator tags
		"required":    "وارد کردن فیلد {0} الزامی است.",
		"min":         "طول فیلد {0} باید حداقل {1} کاراکتر باشد.",
		"max":         "طول فیلد {0} حداکثر می‌تواند {1} کاراکتر باشد.",
		"min-items":   "فیلد {0} باید حداقل {1} مورد داشته باشد.",
		"max-items":   "فیلد {0} حداکثر می‌تواند {1} مورد داشته باشد.",
		"min-numeric": "مقدار فیلد {0} باید حداقل {1} باشد.",
		"max-numeric": "مقدار فیلد {0} حداکثر می‌تواند {1} باشد.",
		"oneof":       "مقدار فیلد {0} باید یکی از [{1}] باشد.",
		"gt":          "مقدار فیلد {0} باید بزرگتر از {1} باشد.",
		"gte":         "مقدار فیلد {0} باید بزرگتر یا مساوی {1} باشد.",
		"lt":          "مقدار فیلد {0} باید کوچکتر از {1} باشد.",
		"lte":         "مقدار فیلد {0} باید کوچکتر یا مساوی {1} باشد.",
		"email":       "فرمت ایمیل نامعتبر است.",
	}

	for key, rule := range messages {
		_ = trans.Add(key, rule, true)
	}
}
