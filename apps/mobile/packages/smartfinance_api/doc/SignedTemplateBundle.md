# smartfinance_api.model.SignedTemplateBundle

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**bundleVersion** | **int** |  | 
**taxonomyVersion** | **int** |  | 
**keyId** | **String** |  | 
**signature** | **String** | Ed25519 signature (base64url) over the exact bytes of `bundle` after base64url decoding | 
**publishedAt** | [**DateTime**](DateTime.md) |  | 
**bundle** | **String** | base64url of canonical JSON (RFC 8785) matching catalog/templates/bundle.schema.json | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


