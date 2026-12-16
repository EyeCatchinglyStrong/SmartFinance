# smartfinance_api.api.CatalogApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**getMerchantDictionary**](CatalogApi.md#getmerchantdictionary) | **GET** /v1/catalog/merchant-dictionary | Dictionary delta for the on-device L2 snapshot (Redis-cached by version)
[**getTaxonomy**](CatalogApi.md#gettaxonomy) | **GET** /v1/catalog/taxonomy | Active global category taxonomy (ADR-0009)
[**getTemplateBundle**](CatalogApi.md#gettemplatebundle) | **GET** /v1/catalog/templates | Latest signed parser template bundle if newer than &#x60;since&#x60; (ADR-0006)
[**submitParseStats**](CatalogApi.md#submitparsestats) | **POST** /v1/catalog/parse-stats | Daily per-template matched/fallback counts (consenting devices; counts only)
[**submitSkeletons**](CatalogApi.md#submitskeletons) | **POST** /v1/catalog/skeletons | Structure-only samples of unmatched messages (consenting devices; placeholders only; max 20 per day)


# **getMerchantDictionary**
> DictionaryDelta getMerchantDictionary(since, pageToken, ifNoneMatch)

Dictionary delta for the on-device L2 snapshot (Redis-cached by version)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getCatalogApi();
final int since = 56; // int | 
final String pageToken = pageToken_example; // String | 
final String ifNoneMatch = ifNoneMatch_example; // String | 

try {
    final response = api.getMerchantDictionary(since, pageToken, ifNoneMatch);
    print(response);
} on DioException catch (e) {
    print('Exception when calling CatalogApi->getMerchantDictionary: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **since** | **int**|  | [optional] 
 **pageToken** | **String**|  | [optional] 
 **ifNoneMatch** | **String**|  | [optional] 

### Return type

[**DictionaryDelta**](DictionaryDelta.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getTaxonomy**
> Taxonomy getTaxonomy(ifNoneMatch)

Active global category taxonomy (ADR-0009)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getCatalogApi();
final String ifNoneMatch = ifNoneMatch_example; // String | 

try {
    final response = api.getTaxonomy(ifNoneMatch);
    print(response);
} on DioException catch (e) {
    print('Exception when calling CatalogApi->getTaxonomy: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **ifNoneMatch** | **String**|  | [optional] 

### Return type

[**Taxonomy**](Taxonomy.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getTemplateBundle**
> SignedTemplateBundle getTemplateBundle(since, ifNoneMatch)

Latest signed parser template bundle if newer than `since` (ADR-0006)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getCatalogApi();
final int since = 56; // int | Active bundle version on the device
final String ifNoneMatch = ifNoneMatch_example; // String | 

try {
    final response = api.getTemplateBundle(since, ifNoneMatch);
    print(response);
} on DioException catch (e) {
    print('Exception when calling CatalogApi->getTemplateBundle: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **since** | **int**| Active bundle version on the device | [optional] 
 **ifNoneMatch** | **String**|  | [optional] 

### Return type

[**SignedTemplateBundle**](SignedTemplateBundle.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **submitParseStats**
> submitParseStats(parseStatsBatch)

Daily per-template matched/fallback counts (consenting devices; counts only)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getCatalogApi();
final ParseStatsBatch parseStatsBatch = {"day":"2026-11-14","bundle_version":42,"counts":[{"template_id":"saman_debit_v2","matched":6,"fallback":0},{"template_id":"_generic","matched":0,"fallback":1}]}; // ParseStatsBatch | 

try {
    api.submitParseStats(parseStatsBatch);
} on DioException catch (e) {
    print('Exception when calling CatalogApi->submitParseStats: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **parseStatsBatch** | [**ParseStatsBatch**](ParseStatsBatch.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **submitSkeletons**
> SubmitSkeletons202Response submitSkeletons(skeletonBatch)

Structure-only samples of unmatched messages (consenting devices; placeholders only; max 20 per day)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getCatalogApi();
final SkeletonBatch skeletonBatch = {"bundle_version":42,"skeletons":[{"bank_id":"bank-saderat","sender_id":"9890002","skeleton_text":"بانک صادرات: برداشت [مبلغ] ریال از کارت [کارت] در [متن] مانده: [مانده]","skeleton_hash":"3b1f…9a0c"}]}; // SkeletonBatch | 

try {
    final response = api.submitSkeletons(skeletonBatch);
    print(response);
} on DioException catch (e) {
    print('Exception when calling CatalogApi->submitSkeletons: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **skeletonBatch** | [**SkeletonBatch**](SkeletonBatch.md)|  | 

### Return type

[**SubmitSkeletons202Response**](SubmitSkeletons202Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

