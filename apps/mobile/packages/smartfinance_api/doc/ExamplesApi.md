# smartfinance_api.api.ExamplesApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**allocateMoneyExample**](ExamplesApi.md#allocatemoneyexample) | **POST** /v1/_examples/money:allocate | Split an amount into parts by integer ratios


# **allocateMoneyExample**
> AllocateMoneyResponse allocateMoneyExample(allocateMoneyRequest, acceptLanguage, xRequestId)

Split an amount into parts by integer ratios

Copy-from reference for new endpoints. Exercises Receive[T] binding, validation, a use case, the Money kernel, and localized problem documents. Only routed when APP_ENV is not `production`. 

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getExamplesApi();
final AllocateMoneyRequest allocateMoneyRequest = {"total":{"amount_minor":"1000","currency":"IRR"},"ratios":[1,1,1]}; // AllocateMoneyRequest | 
final String acceptLanguage = acceptLanguage_example; // String | Preferred language for problem documents. `fa` (default) or `en`.
final String xRequestId = xRequestId_example; // String | Caller-supplied correlation ID. Replaced if it does not match the pattern.

try {
    final response = api.allocateMoneyExample(allocateMoneyRequest, acceptLanguage, xRequestId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling ExamplesApi->allocateMoneyExample: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **allocateMoneyRequest** | [**AllocateMoneyRequest**](AllocateMoneyRequest.md)|  | 
 **acceptLanguage** | **String**| Preferred language for problem documents. `fa` (default) or `en`. | [optional] 
 **xRequestId** | **String**| Caller-supplied correlation ID. Replaced if it does not match the pattern. | [optional] 

### Return type

[**AllocateMoneyResponse**](AllocateMoneyResponse.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

