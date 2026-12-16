# smartfinance_api.model.RegisterDeviceRequest

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**publicKey** | **String** | Ed25519 public key, base64url (SPKI DER) | 
**nonce** | **String** |  | 
**signature** | **String** | Ed25519 signature over the nonce bytes, base64url | 
**platform** | **String** |  | 
**appVersion** | **String** |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


