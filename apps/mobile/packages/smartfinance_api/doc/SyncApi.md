# smartfinance_api.api.SyncApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**deleteSyncReplica**](SyncApi.md#deletesyncreplica) | **DELETE** /v1/sync/replica | Delete the caller&#39;s replica rows and rollups (the account remains)
[**getDashboardSummary**](SyncApi.md#getdashboardsummary) | **GET** /v1/dashboard/summary | Monthly totals by category from rollups (synced users only; no per-transaction data)
[**getSyncStatus**](SyncApi.md#getsyncstatus) | **GET** /v1/sync/status | Whether the caller has a replica, its size, and how many devices synced in the last 30 days
[**syncPull**](SyncApi.md#syncpull) | **GET** /v1/sync/pull | Records changed after the cursor (server sequence), up to 500 per page
[**syncPush**](SyncApi.md#syncpush) | **POST** /v1/sync/push | Upsert up to 500 changed records (LWW per record); one transaction per batch


# **deleteSyncReplica**
> deleteSyncReplica()

Delete the caller's replica rows and rollups (the account remains)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSyncApi();

try {
    api.deleteSyncReplica();
} on DioException catch (e) {
    print('Exception when calling SyncApi->deleteSyncReplica: $e\n');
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

# **getDashboardSummary**
> DashboardSummary getDashboardSummary(month)

Monthly totals by category from rollups (synced users only; no per-transaction data)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSyncApi();
final int month = 140308; // int | Jalali yyyymm

try {
    final response = api.getDashboardSummary(month);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SyncApi->getDashboardSummary: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **month** | **int**| Jalali yyyymm | 

### Return type

[**DashboardSummary**](DashboardSummary.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getSyncStatus**
> SyncStatus getSyncStatus()

Whether the caller has a replica, its size, and how many devices synced in the last 30 days

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSyncApi();

try {
    final response = api.getSyncStatus();
    print(response);
} on DioException catch (e) {
    print('Exception when calling SyncApi->getSyncStatus: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**SyncStatus**](SyncStatus.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **syncPull**
> SyncPullResponse syncPull(cursor, limit)

Records changed after the cursor (server sequence), up to 500 per page

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSyncApi();
final String cursor = 98100; // String | 
final int limit = 56; // int | 

try {
    final response = api.syncPull(cursor, limit);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SyncApi->syncPull: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **cursor** | **String**|  | 
 **limit** | **int**|  | [optional] [default to 500]

### Return type

[**SyncPullResponse**](SyncPullResponse.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **syncPush**
> SyncPushResponse syncPush(idempotencyKey, syncPushRequest)

Upsert up to 500 changed records (LWW per record); one transaction per batch

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getSyncApi();
final String idempotencyKey = idempotencyKey_example; // String | 
final SyncPushRequest syncPushRequest = {"device_id":"0193a1b2-0000-7000-8000-00000000d001","records":[{"table":"transactions","id":"0193c000-0000-7000-8000-000000000101","version":3,"updated_at":"2026-11-15T14:59:00Z","deleted_at":null,"fields":{"account_id":"0193c000-0000-7000-8000-000000000001","occurred_at":"2026-11-15T09:12:00Z","amount_minor":"2840000","currency":"IRR","direction":"expense","type":"purchase","category_id":"food.restaurant","status":"confirmed","merchant_name":"اسنپ‌فود","note":null}}]}; // SyncPushRequest | 

try {
    final response = api.syncPush(idempotencyKey, syncPushRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SyncApi->syncPush: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **idempotencyKey** | **String**|  | 
 **syncPushRequest** | [**SyncPushRequest**](SyncPushRequest.md)|  | 

### Return type

[**SyncPushResponse**](SyncPushResponse.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

