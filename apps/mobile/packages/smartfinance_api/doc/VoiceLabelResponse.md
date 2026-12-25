# smartfinance_api.model.VoiceLabelResponse

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**transcript** | **String** | What was recognized, scrubbed. |
**outcome** | **String** |  |
**proposals** | [**BuiltList&lt;VoiceLabelResponseProposalsInner&gt;**](VoiceLabelResponseProposalsInner.md) | One when matched, several when ambiguous, none otherwise. Best first. |
**spokenAmountMinor** | **String** | Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.  | [optional]
**spokenMerchantText** | **String** |  | [optional]
**level** | **String** | Provenance (INV-6): what resolved the row. cache repeats an answer given minutes ago. | [optional]
**sttModelId** | **String** | Speech recognition model and revision. Empty when a transcript was sent. | [optional]
**modelId** | **String** |  | [optional]
**promptVersion** | **String** |  | [optional]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)
