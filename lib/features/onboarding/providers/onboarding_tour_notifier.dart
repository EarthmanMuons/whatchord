import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../persistence/onboarding_preferences_keys.dart';

final onboardingTourProvider =
    NotifierProvider<OnboardingTourNotifier, OnboardingTourState>(
      OnboardingTourNotifier.new,
    );

class OnboardingTourState {
  const OnboardingTourState({required this.hasSeenTour});

  final bool hasSeenTour;

  /// Whether the guided tour should auto-start (first launch only).
  bool get shouldStartTour => !hasSeenTour;

  OnboardingTourState copyWith({bool? hasSeenTour}) {
    return OnboardingTourState(hasSeenTour: hasSeenTour ?? this.hasSeenTour);
  }
}

class OnboardingTourNotifier extends Notifier<OnboardingTourState> {
  @override
  OnboardingTourState build() {
    final store = ref.watch(settingsStoreProvider);
    final hasSeen =
        store.getBool(OnboardingPreferencesKeys.hasSeenTour) ?? false;
    return OnboardingTourState(hasSeenTour: hasSeen);
  }

  Future<void> markSeen() async {
    if (state.hasSeenTour) return;

    state = state.copyWith(hasSeenTour: true);

    final store = ref.read(settingsStoreProvider);
    await store.setBool(OnboardingPreferencesKeys.hasSeenTour, true);
  }
}
