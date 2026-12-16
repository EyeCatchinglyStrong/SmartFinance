# smartfinance_api.model.OtpProblem

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**type** | **String** | Stable identifier under https://smartfinance.ir/problems/. | 
**title** | **String** | Short localized summary. | 
**status** | **int** |  | 
**detail** | **String** | Localized human-readable explanation. Never contains stack traces. | [optional] 
**instance** | **String** | Request path that produced the error. | 
**requestId** | **String** |  | 
**invalidParams** | [**BuiltList&lt;InvalidParam&gt;**](InvalidParam.md) |  | [optional] 
**remainingAttempts** | **int** |  | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


