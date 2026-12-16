# smartfinance_api.api.SystemApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**getHealth**](SystemApi.md#gethealth) | **GET** /health | Overall health with per-dependency checks (same body as /readyz)
[**getLive**](SystemApi.md#getlive) | **GET** /live | Liveness probe (alias of /healthz)
[**getLiveness**](SystemApi.md#getliveness) | **GET** /healthz | Liveness probe
[**getReadiness**](SystemApi.md#getreadiness) | **GET** /readyz | Readiness probe
[**getReady**](SystemApi.md#getready) | **GET** /ready | Readiness probe (alias of /readyz)


# **getHealth**
> Readiness getHealth()

Overall health with per-dependency checks (same body as /readyz)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSystemApi();

try {
    final response = api.getHealth();
    print(response);
} on DioException catch (e) {
    print('Exception when calling SystemApi->getHealth: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**Readiness**](Readiness.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getLive**
> Liveness getLive()

Liveness probe (alias of /healthz)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSystemApi();

try {
    final response = api.getLive();
    print(response);
} on DioException catch (e) {
    print('Exception when calling SystemApi->getLive: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**Liveness**](Liveness.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getLiveness**
> Liveness getLiveness()

Liveness probe

Returns 200 whenever the process is up. Never touches dependencies.

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSystemApi();

try {
    final response = api.getLiveness();
    print(response);
} on DioException catch (e) {
    print('Exception when calling SystemApi->getLiveness: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**Liveness**](Liveness.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getReadiness**
> Readiness getReadiness()

Readiness probe

Checks required dependencies. The database is required; the AI service is optional and reported as `degraded` without failing readiness. 

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSystemApi();

try {
    final response = api.getReadiness();
    print(response);
} on DioException catch (e) {
    print('Exception when calling SystemApi->getReadiness: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**Readiness**](Readiness.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getReady**
> Readiness getReady()

Readiness probe (alias of /readyz)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSystemApi();

try {
    final response = api.getReady();
    print(response);
} on DioException catch (e) {
    print('Exception when calling SystemApi->getReady: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**Readiness**](Readiness.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

