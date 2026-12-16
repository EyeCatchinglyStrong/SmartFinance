# smartfinance_api.api.AuthApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**deleteMe**](AuthApi.md#deleteme) | **DELETE** /v1/me | Permanently delete the signed-in user (crypto-shred DEK, delete replica, revoke devices, emit user.deleted). Idempotent.
[**getCaptchaChallenge**](AuthApi.md#getcaptchachallenge) | **GET** /v1/auth/captcha | ALTCHA proof-of-work challenge (single-use solution, 5-minute expiry)
[**getMe**](AuthApi.md#getme) | **GET** /v1/me | Current signed-in user (403 for guest tokens)
[**logout**](AuthApi.md#logout) | **POST** /v1/auth/logout | Revoke this device&#39;s refresh family and the current access token
[**refreshToken**](AuthApi.md#refreshtoken) | **POST** /v1/auth/token/refresh | Rotate a refresh token (reuse of an old token revokes the device&#39;s whole token family)
[**sendOtp**](AuthApi.md#sendotp) | **POST** /v1/auth/otp/send | Send a 5-digit one-time code by SMS or Bale (delivered via the OTP provider)
[**verifyOtp**](AuthApi.md#verifyotp) | **POST** /v1/auth/otp/verify | Verify the code; creates or finds the user and links this device in one transaction


# **deleteMe**
> deleteMe()

Permanently delete the signed-in user (crypto-shred DEK, delete replica, revoke devices, emit user.deleted). Idempotent.

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAuthApi();

try {
    api.deleteMe();
} on DioException catch (e) {
    print('Exception when calling AuthApi->deleteMe: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getCaptchaChallenge**
> AltchaChallenge getCaptchaChallenge()

ALTCHA proof-of-work challenge (single-use solution, 5-minute expiry)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAuthApi();

try {
    final response = api.getCaptchaChallenge();
    print(response);
} on DioException catch (e) {
    print('Exception when calling AuthApi->getCaptchaChallenge: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AltchaChallenge**](AltchaChallenge.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getMe**
> Me getMe()

Current signed-in user (403 for guest tokens)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAuthApi();

try {
    final response = api.getMe();
    print(response);
} on DioException catch (e) {
    print('Exception when calling AuthApi->getMe: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**Me**](Me.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **logout**
> logout()

Revoke this device's refresh family and the current access token

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAuthApi();

try {
    api.logout();
} on DioException catch (e) {
    print('Exception when calling AuthApi->logout: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **refreshToken**
> TokenPair refreshToken(refreshRequest)

Rotate a refresh token (reuse of an old token revokes the device's whole token family)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAuthApi();
final RefreshRequest refreshRequest = {"refresh_token":"rt_synthetic_opaque_value"}; // RefreshRequest | 

try {
    final response = api.refreshToken(refreshRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AuthApi->refreshToken: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **refreshRequest** | [**RefreshRequest**](RefreshRequest.md)|  | 

### Return type

[**TokenPair**](TokenPair.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **sendOtp**
> SendOtpResponse sendOtp(sendOtpRequest, acceptLanguage)

Send a 5-digit one-time code by SMS or Bale (delivered via the OTP provider)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAuthApi();
final SendOtpRequest sendOtpRequest = {"phone":"+989123456789","channel":"sms","captcha":"eyJhbGdvcml0aG0iOiJTSEEtMjU2In0"}; // SendOtpRequest | 
final String acceptLanguage = acceptLanguage_example; // String | Preferred language for problem documents. `fa` (default) or `en`.

try {
    final response = api.sendOtp(sendOtpRequest, acceptLanguage);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AuthApi->sendOtp: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **sendOtpRequest** | [**SendOtpRequest**](SendOtpRequest.md)|  | 
 **acceptLanguage** | **String**| Preferred language for problem documents. `fa` (default) or `en`. | [optional] 

### Return type

[**SendOtpResponse**](SendOtpResponse.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **verifyOtp**
> VerifyOtpResponse verifyOtp(verifyOtpRequest, acceptLanguage)

Verify the code; creates or finds the user and links this device in one transaction

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getAuthApi();
final VerifyOtpRequest verifyOtpRequest = {"phone":"+989123456789","code":"48213"}; // VerifyOtpRequest | 
final String acceptLanguage = acceptLanguage_example; // String | Preferred language for problem documents. `fa` (default) or `en`.

try {
    final response = api.verifyOtp(verifyOtpRequest, acceptLanguage);
    print(response);
} on DioException catch (e) {
    print('Exception when calling AuthApi->verifyOtp: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **verifyOtpRequest** | [**VerifyOtpRequest**](VerifyOtpRequest.md)|  | 
 **acceptLanguage** | **String**| Preferred language for problem documents. `fa` (default) or `en`. | [optional] 

### Return type

[**VerifyOtpResponse**](VerifyOtpResponse.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

