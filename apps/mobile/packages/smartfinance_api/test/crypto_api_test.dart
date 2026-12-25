import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for CryptoApi
void main() {
  final instance = SmartfinanceApi().getCryptoApi();

  group(CryptoApi, () {
    // Balances for up to 20 public addresses (addresses only in the body; never logged or stored except as a hashed cache key)
    //
    //Future<CryptoBalancesResponse> getCryptoBalances(CryptoBalancesRequest cryptoBalancesRequest) async
    test('test getCryptoBalances', () async {
      // TODO
    });

    // Unit prices in USD cents and IRR Rials with 24h change (cached 5 min, stale fallback)
    //
    //Future<CryptoPricesResponse> getCryptoPrices(String symbols) async
    test('test getCryptoPrices', () async {
      // TODO
    });

  });
}
