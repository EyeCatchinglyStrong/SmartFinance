# smartfinance_api.model.SpaceDetail

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**name** | **String** |  | 
**myMemberId** | **String** |  | 
**myRole** | **String** |  | 
**inviteCode** | **String** | Present for the owner only | [optional] 
**inviteExpiresAt** | [**DateTime**](DateTime.md) |  | [optional] 
**currency** | **String** | ISO 4217 alphabetic code. | 
**totalSpentMinor** | **String** | Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.  | 
**members** | [**BuiltList&lt;SpaceMember&gt;**](SpaceMember.md) |  | 
**pendingSettlements** | [**BuiltList&lt;Settlement&gt;**](Settlement.md) |  | [optional] 
**expenses** | [**SpaceExpensePage**](SpaceExpensePage.md) |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


