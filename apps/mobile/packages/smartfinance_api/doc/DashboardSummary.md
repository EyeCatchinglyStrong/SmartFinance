# smartfinance_api.model.DashboardSummary

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**month** | **int** |  | 
**currency** | **String** | ISO 4217 alphabetic code. | 
**incomeMinor** | **String** | Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.  | 
**expenseMinor** | **String** | Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.  | 
**categories** | [**BuiltList&lt;DashboardCategoryTotal&gt;**](DashboardCategoryTotal.md) |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


