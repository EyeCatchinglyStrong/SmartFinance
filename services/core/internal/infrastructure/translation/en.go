package translation

import ut "github.com/go-playground/universal-translator"

// registerEnTranslations registers English translations for validation tags and problem messages.
func registerEnTranslations(trans ut.Translator) {
	messages := map[string]string{
		"validation-failed":          "Input Validation Failed",
		"validation-failed-detail":   "One or more submitted fields are invalid.",
		"not-found":                  "Resource Not Found",
		"not-found-detail":           "The requested resource was not found on the server.",
		"conflict":                   "Resource Conflict",
		"conflict-detail":            "The request could not be completed due to a conflict with current resource state.",
		"unauthorized":               "Unauthorized",
		"unauthorized-detail":        "Authentication is required to access this resource.",
		"forbidden":                  "Forbidden",
		"forbidden-detail":           "You do not have permission to perform this action.",
		"method-not-allowed":         "Method Not Allowed",
		"method-not-allowed-detail":  "The HTTP method is not supported for this route.",
		"internal-error":             "An unexpected server error occurred.",
		"internal-error-detail":      "An internal server error occurred. Please try again later.",
		"rate-limited":               "Too Many Requests",
		"rate-limited-detail":        "Please wait before trying again.",
		"service-unavailable":        "Service Unavailable",
		"service-unavailable-detail": "External provider services are temporarily unavailable. Please try again later.",
		"search-unavailable":         "Smart Search Unavailable",
		"search-unavailable-detail":  "Search by the text of your transactions for now.",

		// Auth & OTP problem slugs (005/T009)
		"captcha-required":                 "Verification Required",
		"captcha-required-detail":          "Please complete the verification challenge and try again.",
		"captcha-invalid":                  "Invalid Verification Challenge",
		"captcha-invalid-detail":           "The verification solution is invalid or expired.",
		"otp-invalid":                      "Incorrect Verification Code",
		"otp-invalid-detail":               "The entered verification code is incorrect.",
		"otp-expired":                      "Verification Code Expired",
		"otp-expired-detail":               "The verification code has expired or been invalidated. Request a new code.",
		"otp-delivery-unavailable":         "Code Delivery Unavailable",
		"otp-delivery-unavailable-detail":  "Unable to send the code via this channel right now. Please try the alternative channel.",
		"device-already-registered":        "Device Already Registered",
		"device-already-registered-detail": "This device public key is already registered.",
		"nonce-invalid":                    "Invalid Registration Nonce",
		"nonce-invalid-detail":             "The device registration nonce is invalid or expired.",

		// Money errors
		"money_non_integer":        "Amount must be an integer in Rials.",
		"money_currency_mismatch":  "Currency mismatch.",
		"money_overflow":           "Monetary arithmetic overflow.",
		"money_invalid_allocation": "Invalid allocation ratios.",
		"money_invalid_currency":   "Invalid currency.",

		// Validator tags
		"required":    "Field {0} is required.",
		"min":         "Field {0} must be at least {1} characters.",
		"max":         "Field {0} may not exceed {1} characters.",
		"min-items":   "Field {0} must contain at least {1} item(s).",
		"max-items":   "Field {0} may not contain more than {1} item(s).",
		"min-numeric": "Field {0} must be at least {1}.",
		"max-numeric": "Field {0} may not be greater than {1}.",
		"oneof":       "Field {0} must be one of [{1}].",
		"gt":          "Field {0} must be greater than {1}.",
		"gte":         "Field {0} must be greater than or equal to {1}.",
		"lt":          "Field {0} must be less than {1}.",
		"lte":         "Field {0} must be less than or equal to {1}.",
		"email":       "Invalid email format.",
	}

	for key, rule := range messages {
		_ = trans.Add(key, rule, true)
	}
}
