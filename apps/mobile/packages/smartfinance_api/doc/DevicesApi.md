# smartfinance_api.api.DevicesApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**createDeviceChallenge**](DevicesApi.md#createdevicechallenge) | **POST** /v1/devices/challenge | Get a single-use nonce for device registration (valid 60 s)
[**deleteMyDevice**](DevicesApi.md#deletemydevice) | **DELETE** /v1/devices/me | Revoke the calling device (guest or linked). For a linked device whose user token is unavailable, also deletes the linked user. Authenticated by a device or user token.
[**registerDevice**](DevicesApi.md#registerdevice) | **POST** /v1/devices/register | Register an anonymous device by public key and receive a guest token pair


# **createDeviceChallenge**
> DeviceChallenge createDeviceChallenge()

Get a single-use nonce for device registration (valid 60 s)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getDevicesApi();

try {
    final response = api.createDeviceChallenge();
    print(response);
} on DioException catch (e) {
    print('Exception when calling DevicesApi->createDeviceChallenge: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**DeviceChallenge**](DeviceChallenge.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteMyDevice**
> deleteMyDevice(deleteLinkedUser)

Revoke the calling device (guest or linked). For a linked device whose user token is unavailable, also deletes the linked user. Authenticated by a device or user token.

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getDevicesApi();
final bool deleteLinkedUser = true; // bool | When true and the device is linked, run the full user deletion (same as DELETE /v1/me).

try {
    api.deleteMyDevice(deleteLinkedUser);
} on DioException catch (e) {
    print('Exception when calling DevicesApi->deleteMyDevice: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **deleteLinkedUser** | **bool**| When true and the device is linked, run the full user deletion (same as DELETE /v1/me). | [optional] [default to false]

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **registerDevice**
> RegisterDeviceResponse registerDevice(registerDeviceRequest)

Register an anonymous device by public key and receive a guest token pair

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getDevicesApi();
final RegisterDeviceRequest registerDeviceRequest = {"public_key":"MCowBQYDK2VwAyEAx3k0sYntheticKeyBase64Only000000=","nonce":"q8Zp3m0cJ2v1bXkR8tW4yA","signature":"c3ludGhldGljLXNpZ25hdHVyZQ","platform":"android","app_version":"0.1.0"}; // RegisterDeviceRequest | 

try {
    final response = api.registerDevice(registerDeviceRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling DevicesApi->registerDevice: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **registerDeviceRequest** | [**RegisterDeviceRequest**](RegisterDeviceRequest.md)|  | 

### Return type

[**RegisterDeviceResponse**](RegisterDeviceResponse.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

