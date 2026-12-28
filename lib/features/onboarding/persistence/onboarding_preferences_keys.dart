/// Storage keys for onboarding preferences.
abstract final class OnboardingPreferencesKeys {
  /// Saved under the name of the tour the guide replaced, so people who have
  /// seen either are not shown it again.
  static const String hasSeenGuide = 'onboarding.hasSeenTour';
}
