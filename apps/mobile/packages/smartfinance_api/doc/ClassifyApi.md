# smartfinance_api.api.ClassifyApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**classifySync**](ClassifyApi.md#classifysync) | **POST** /v1/classify | Classify up to 50 scrubbed items interactively (3 s deadline; falls back to empty predictions when AI is unavailable)
[**createClassifyJob**](ClassifyApi.md#createclassifyjob) | **POST** /v1/classify/jobs | Async batch classification (backfill), up to 500 items; processed via outbox -&gt; RabbitMQ -&gt; ai-worker
[**getClassifyJob**](ClassifyApi.md#getclassifyjob) | **GET** /v1/classify/jobs/{job_id} | Poll a job (results kept 72 h; only the creating device can read it)
[**submitFeedback**](ClassifyApi.md#submitfeedback) | **POST** /v1/feedback | Consented, anonymized correction vote (contributor is an HMAC; k-anonymous promotion in AI)


# **classifySync**
> ClassifyResponse classifySync(idempotencyKey, classifyRequest)

Classify up to 50 scrubbed items interactively (3 s deadline; falls back to empty predictions when AI is unavailable)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getClassifyApi();
final String idempotencyKey = idempotencyKey_example; // String | 
final ClassifyRequest classifyRequest = {"taxonomy_version":1,"items":[{"item_id":"a1","merchant_text":"هایپراستار ارم","merchant_key":"هایپراستار ارم","direction":"debit","amount_bucket":5,"bank_id":"bank-saman","txn_type":"purchase"}]}; // ClassifyRequest | 

try {
    final response = api.classifySync(idempotencyKey, classifyRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling ClassifyApi->classifySync: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **idempotencyKey** | **String**|  | 
 **classifyRequest** | [**ClassifyRequest**](ClassifyRequest.md)|  | 

### Return type

[**ClassifyResponse**](ClassifyResponse.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createClassifyJob**
> ClassifyJobStatus createClassifyJob(idempotencyKey, classifyJobRequest)

Async batch classification (backfill), up to 500 items; processed via outbox -> RabbitMQ -> ai-worker

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getClassifyApi();
final String idempotencyKey = idempotencyKey_example; // String | 
final ClassifyJobRequest classifyJobRequest = ; // ClassifyJobRequest | 

try {
    final response = api.createClassifyJob(idempotencyKey, classifyJobRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling ClassifyApi->createClassifyJob: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **idempotencyKey** | **String**|  | 
 **classifyJobRequest** | [**ClassifyJobRequest**](ClassifyJobRequest.md)|  | 

### Return type

[**ClassifyJobStatus**](ClassifyJobStatus.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getClassifyJob**
> ClassifyJobStatus getClassifyJob(jobId)

Poll a job (results kept 72 h; only the creating device can read it)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getClassifyApi();
final String jobId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    final response = api.getClassifyJob(jobId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling ClassifyApi->getClassifyJob: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **jobId** | **String**|  | 

### Return type

[**ClassifyJobStatus**](ClassifyJobStatus.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **submitFeedback**
> submitFeedback(idempotencyKey, feedbackRequest)

Consented, anonymized correction vote (contributor is an HMAC; k-anonymous promotion in AI)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getClassifyApi();
final String idempotencyKey = idempotencyKey_example; // String | 
final FeedbackRequest feedbackRequest = {"merchant_text":"کافه ونوس","merchant_key":"کافه ونوس","from_category_id":"food.groceries","to_category_id":"food.cafe","from_level":"llm","model_ref":"gpt-4o-mini/classify.v3","taxonomy_version":1}; // FeedbackRequest | 

try {
    api.submitFeedback(idempotencyKey, feedbackRequest);
} on DioException catch (e) {
    print('Exception when calling ClassifyApi->submitFeedback: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **idempotencyKey** | **String**|  | 
 **feedbackRequest** | [**FeedbackRequest**](FeedbackRequest.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

