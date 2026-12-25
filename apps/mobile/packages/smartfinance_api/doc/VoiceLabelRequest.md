# smartfinance_api.model.VoiceLabelRequest

## Load the model package
```dart
import 'package:smartfinance_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**transcript** | **String** | A phrase the device already has as text. Sent instead of audio. | [optional]
**locale** | **String** |  | [optional] [default to 'fa']
**candidates** | [**BuiltList&lt;VoiceCandidate&gt;**](VoiceCandidate.md) | The device's own shortlist, scrubbed; no raw message text, no account or card number, no IBAN, no person name. Order is not significant.  |
**taxonomyVersion** | **int** |  |
**now** | [**DateTime**](DateTime.md) | The device's clock, so «دیروز» resolves against the user's day. | [optional]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)
