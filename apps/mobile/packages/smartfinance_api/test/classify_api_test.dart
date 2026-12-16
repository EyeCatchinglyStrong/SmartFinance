import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for ClassifyApi
void main() {
  final instance = SmartfinanceApi().getClassifyApi();

  group(ClassifyApi, () {
    // Classify up to 50 scrubbed items interactively (3 s deadline; falls back to empty predictions when AI is unavailable)
    //
    //Future<ClassifyResponse> classifySync(String idempotencyKey, ClassifyRequest classifyRequest) async
    test('test classifySync', () async {
      // TODO
    });

    // Async batch classification (backfill), up to 500 items; processed via outbox -> RabbitMQ -> ai-worker
    //
    //Future<ClassifyJobStatus> createClassifyJob(String idempotencyKey, ClassifyJobRequest classifyJobRequest) async
    test('test createClassifyJob', () async {
      // TODO
    });

    // Poll a job (results kept 72 h; only the creating device can read it)
    //
    //Future<ClassifyJobStatus> getClassifyJob(String jobId) async
    test('test getClassifyJob', () async {
      // TODO
    });

    // Consented, anonymized correction vote (contributor is an HMAC; k-anonymous promotion in AI)
    //
    //Future submitFeedback(String idempotencyKey, FeedbackRequest feedbackRequest) async
    test('test submitFeedback', () async {
      // TODO
    });

  });
}
