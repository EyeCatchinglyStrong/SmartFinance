/// Route redirect guard for S01 onboarding and M04 app lock (005/T028, FR-006).
String? computeAppRedirect({
  required String currentPath,
  required bool onboardingCompleted,
  required bool isLocked,
  bool demoMode = false,
}) {
  if (demoMode) {
    return null;
  }
  if (isLocked) {
    return currentPath == '/lock' ? null : '/lock';
  }
  const onboardingAllowedPaths = {
    '/',
    '/login',
    '/auth',
    '/onboarding/sms-rationale',
  };
  if (!onboardingCompleted && !onboardingAllowedPaths.contains(currentPath)) {
    return '/';
  }
  return null;
}
