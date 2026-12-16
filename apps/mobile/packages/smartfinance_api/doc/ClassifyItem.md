# smartfinance_api.model.ClassifyItem

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**itemId** | **String** |  | 
**merchantText** | **String** | Scrubbed on device; scrubbed again by core and AI | 
**merchantKey** | **String** |  | 
**direction** | **String** |  | 
**amountBucket** | **int** | floor(log10(amount_minor)); never the exact amount | 
**bankId** | **String** |  | [optional] 
**txnType** | **String** |  | 
**locale** | **String** |  | [optional] [default to 'fa']

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


