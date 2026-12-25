# smartfinance_api.model.VoiceCandidate

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**rowId** | **String** | Opaque device-side id, echoed back on a proposal. |
**amountMinor** | **String** | Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.  |
**currency** | **String** | ISO 4217 alphabetic code. |
**direction** | **String** |  | [optional]
**occurredAt** | [**DateTime**](DateTime.md) |  |
**merchantDisplay** | **String** | Empty when the row is unlabelled. | [optional]
**categoryId** | **String** |  | [optional]
**note** | **String** | Short description the device already shows, from the parsed template rather than the raw message. Often the only clue an unlabelled row carries.  | [optional]
**labelSource** | **String** | Who last set this row's label. A row the user labelled is never replaced silently. |

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)
