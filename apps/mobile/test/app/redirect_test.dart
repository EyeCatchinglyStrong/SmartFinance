import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app/redirect.dart';

void main() {
  test('computeAppRedirect enforces lock, onboarding, and demoMode bypass', () {
    // Locked overrides everything except /lock
    expect(
      computeAppRedirect(
        currentPath: '/dashboard',
        onboardingCompleted: true,
        isLocked: true,
      ),
      '/lock',
    );
    expect(
      computeAppRedirect(
        currentPath: '/lock',
        onboardingCompleted: true,
        isLocked: true,
      ),
      isNull,
    );

    // Not onboarded -> /, except onboarding & auth entry routes
    expect(
      computeAppRedirect(
        currentPath: '/dashboard',
        onboardingCompleted: false,
        isLocked: false,
      ),
      '/',
    );
    expect(
      computeAppRedirect(
        currentPath: '/',
        onboardingCompleted: false,
        isLocked: false,
      ),
      isNull,
    );
    expect(
      computeAppRedirect(
        currentPath: '/login',
        onboardingCompleted: false,
        isLocked: false,
      ),
      isNull,
    );
    expect(
      computeAppRedirect(
        currentPath: '/auth',
        onboardingCompleted: false,
        isLocked: false,
      ),
      isNull,
    );
    expect(
      computeAppRedirect(
        currentPath: '/onboarding/sms-rationale',
        onboardingCompleted: false,
        isLocked: false,
      ),
      isNull,
    );

    // Onboarded & unlocked -> passthrough
    expect(
      computeAppRedirect(
        currentPath: '/dashboard',
        onboardingCompleted: true,
        isLocked: false,
      ),
      isNull,
    );

    // DEMO_MODE=true always passes through
    expect(
      computeAppRedirect(
        currentPath: '/dashboard',
        onboardingCompleted: false,
        isLocked: true,
        demoMode: true,
      ),
      isNull,
    );
  });
}
