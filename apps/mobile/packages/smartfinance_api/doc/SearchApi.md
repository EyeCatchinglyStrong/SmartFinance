# smartfinance_api.api.SearchApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**interpretSearch**](SearchApi.md#interpretsearch) | **POST** /v1/search/interpret | Turn a natural-language ledger query into a structured filter (RAG over taxonomy + merchant catalog). The device applies the filter locally.


# **interpretSearch**
> InterpretResponse interpretSearch(interpretRequest)

Turn a natural-language ledger query into a structured filter (RAG over taxonomy + merchant catalog). The device applies the filter locally.

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSearchApi();
final InterpretRequest interpretRequest = {"query":"قهوه‌های ماه پیش بالای ۲۰۰ هزار تومان","locale":"fa","today_jalali":"1405-08-15","taxonomy_version":1}; // InterpretRequest | 

try {
    final response = api.interpretSearch(interpretRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SearchApi->interpretSearch: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **interpretRequest** | [**InterpretRequest**](InterpretRequest.md)|  | 

### Return type

[**InterpretResponse**](InterpretResponse.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

