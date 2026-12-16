# smartfinance_api.model.SyncPulledRecord

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**table** | [**SyncTable**](SyncTable.md) |  | 
**id** | **String** | Device-generated UUIDv7 | 
**version** | **int** |  | 
**updatedAt** | [**DateTime**](DateTime.md) |  | 
**deletedAt** | [**DateTime**](DateTime.md) |  | [optional] 
**fields** | [**BuiltMap&lt;String, JsonObject&gt;**](JsonObject.md) | Allow-listed columns for the table (see specs/016-cloud-sync/data-model.md). Money fields are MinorUnits strings. Unknown keys are rejected. | 
**serverSeq** | **String** |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


