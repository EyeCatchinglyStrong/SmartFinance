import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for SystemApi
void main() {
  final instance = SmartfinanceApi().getSystemApi();

  group(SystemApi, () {
    // Overall health with per-dependency checks (same body as /readyz)
    //
    //Future<Readiness> getHealth() async
    test('test getHealth', () async {
      // TODO
    });

    // Liveness probe (alias of /healthz)
    //
    //Future<Liveness> getLive() async
    test('test getLive', () async {
      // TODO
    });

    // Liveness probe
    //
    // Returns 200 whenever the process is up. Never touches dependencies.
    //
    //Future<Liveness> getLiveness() async
    test('test getLiveness', () async {
      // TODO
    });

    // Readiness probe
    //
    // Checks required dependencies. The database is required; the AI service is optional and reported as `degraded` without failing readiness. 
    //
    //Future<Readiness> getReadiness() async
    test('test getReadiness', () async {
      // TODO
    });

    // Readiness probe (alias of /readyz)
    //
    //Future<Readiness> getReady() async
    test('test getReady', () async {
      // TODO
    });

  });
}
