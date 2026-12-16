# smartfinance_api.api.CryptoApi

## Load the API package
```dart
import 'package:smartfinance_api/api.dart';
```

All URIs are relative to *http://localhost:8080*

Method | HTTP request | Description
------------- | ------------- | -------------
[**getCryptoBalances**](CryptoApi.md#getcryptobalances) | **POST** /v1/crypto/balances | Balances for up to 20 public addresses (addresses only in the body; never logged or stored except as a hashed cache key)
[**getCryptoPrices**](CryptoApi.md#getcryptoprices) | **GET** /v1/crypto/prices | Unit prices in USD cents and IRR Rials with 24h change (cached 5 min, stale fallback)


# **getCryptoBalances**
> CryptoBalancesResponse getCryptoBalances(cryptoBalancesRequest)

Balances for up to 20 public addresses (addresses only in the body; never logged or stored except as a hashed cache key)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getCryptoApi();
final CryptoBalancesRequest cryptoBalancesRequest = {"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"},{"chain":"bitcoin","network":"bitcoin","address":"bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq"}]}; // CryptoBalancesRequest | 

try {
    final response = api.getCryptoBalances(cryptoBalancesRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling CryptoApi->getCryptoBalances: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **cryptoBalancesRequest** | [**CryptoBalancesRequest**](CryptoBalancesRequest.md)|  | 

### Return type

[**CryptoBalancesResponse**](CryptoBalancesResponse.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getCryptoPrices**
> CryptoPricesResponse getCryptoPrices(symbols)

Unit prices in USD cents and IRR Rials with 24h change (cached 5 min, stale fallback)

### Example
```dart
import 'package:smartfinance_api/api.dart';

final api = SmartfinanceApi().getCryptoApi();
final String symbols = BTC,ETH,USDT; // String | 

try {
    final response = api.getCryptoPrices(symbols);
    print(response);
} on DioException catch (e) {
    print('Exception when calling CryptoApi->getCryptoPrices: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **symbols** | **String**|  | 

### Return type

[**CryptoPricesResponse**](CryptoPricesResponse.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json, application/problem+json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

