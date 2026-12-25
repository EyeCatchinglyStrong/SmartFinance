# smartfinance_api.api.SearchApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**interpretSearch**](SearchApi.md#interpretsearch) | **POST** /v1/search/interpret | Turn a natural-language ledger query into a structured filter (RAG over taxonomy + merchant catalog). The device applies the filter locally.
[**resolveVoiceLabel**](SearchApi.md#resolvevoicelabel) | **POST** /v1/voice/label | Resolve a spoken Persian phrase to one of the caller&#39;s own transactions, as a proposal to label it. Nothing is created and nothing is written: the device writes locally after the user confirms (INV-3). Audio and the candidate rows are used for this request only and are neither logged nor stored; the raw message text never leaves the device (INV-1) and the candidates are scrubbed on it (INV-2). Reaches the AI service only through this endpoint (INV-4, ADR-0017). A device may send 60 requests an hour.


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

# **resolveVoiceLabel**
> VoiceLabelResponse resolveVoiceLabel(request, audio)

Resolve a spoken Persian phrase to one of the caller's own transactions, as a proposal to label it. Nothing is created and nothing is written: the device writes locally after the user confirms (INV-3). Audio and the candidate rows are used for this request only and are neither logged nor stored; the raw message text never leaves the device (INV-1) and the candidates are scrubbed on it (INV-2). Reaches the AI service only through this endpoint (INV-4, ADR-0017). A device may send 60 requests an hour.

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSearchApi();
final VoiceLabelRequest request = ; // VoiceLabelRequest |
final MultipartFile audio = BINARY_DATA_HERE; // MultipartFile | Recorded speech, at most 1 MiB (about 30 seconds). One of audio or request.transcript is required. Media type must be one of audio/mp4, audio/mpeg, audio/ogg, audio/wav, audio/webm.

try {
    final response = api.resolveVoiceLabel(request, audio);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SearchApi->resolveVoiceLabel: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **request** | [**VoiceLabelRequest**](VoiceLabelRequest.md)|  |
 **audio** | **MultipartFile**| Recorded speech, at most 1 MiB (about 30 seconds). One of audio or request.transcript is required. Media type must be one of audio/mp4, audio/mpeg, audio/ogg, audio/wav, audio/webm.  | [optional]

### Return type

[**VoiceLabelResponse**](VoiceLabelResponse.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: multipart/form-data
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)
