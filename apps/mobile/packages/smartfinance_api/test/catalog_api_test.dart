import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for CatalogApi
void main() {
  final instance = SmartfinanceApi().getCatalogApi();

  group(CatalogApi, () {
    // Dictionary delta for the on-device L2 snapshot (Redis-cached by version)
    //
    //Future<DictionaryDelta> getMerchantDictionary({ int since, String pageToken, String ifNoneMatch }) async
    test('test getMerchantDictionary', () async {
      // TODO
    });

    // Active global category taxonomy (ADR-0009)
    //
    //Future<Taxonomy> getTaxonomy({ String ifNoneMatch }) async
    test('test getTaxonomy', () async {
      // TODO
    });

    // Latest signed parser template bundle if newer than `since` (ADR-0006)
    //
    //Future<SignedTemplateBundle> getTemplateBundle({ int since, String ifNoneMatch }) async
    test('test getTemplateBundle', () async {
      // TODO
    });

    // Daily per-template matched/fallback counts (consenting devices; counts only)
    //
    //Future submitParseStats(ParseStatsBatch parseStatsBatch) async
    test('test submitParseStats', () async {
      // TODO
    });

    // Structure-only samples of unmatched messages (consenting devices; placeholders only; max 20 per day)
    //
    //Future<SubmitSkeletons202Response> submitSkeletons(SkeletonBatch skeletonBatch) async
    test('test submitSkeletons', () async {
      // TODO
    });

  });
}
