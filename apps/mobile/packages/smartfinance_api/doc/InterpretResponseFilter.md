# smartfinance_api.model.InterpretResponseFilter

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**categoryIds** | **BuiltList&lt;String&gt;** |  | [optional] 
**merchants** | [**BuiltList&lt;InterpretResponseFilterMerchantsInner&gt;**](InterpretResponseFilterMerchantsInner.md) |  | [optional] 
**direction** | **String** |  | [optional] 
**jalaliFrom** | **String** |  | [optional] 
**jalaliTo** | **String** |  | [optional] 
**amountMinMinor** | **String** | Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.  | [optional] 
**amountMaxMinor** | **String** | Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.  | [optional] 
**textTerms** | **BuiltList&lt;String&gt;** |  | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


