# smartfinance_api.model.QualityStats

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**healthy** | **bool** |  | 
**calibratedAccuracyBp** | **int** |  | 
**p95LatencyMs** | **int** |  | 
**offlineResolvedBp** | **int** |  | 
**llmCostUsdCents** | **String** | Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.  | 
**llmShareBp** | **int** |  | 
**levels** | [**BuiltList&lt;QualityStatsLevelsInner&gt;**](QualityStatsLevelsInner.md) |  | 
**buckets** | [**BuiltList&lt;QualityStatsBucketsInner&gt;**](QualityStatsBucketsInner.md) |  | 
**predictionsTotal** | **int** |  | 
**generatedAt** | [**DateTime**](DateTime.md) |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


