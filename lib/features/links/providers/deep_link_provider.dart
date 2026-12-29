import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../models/chord_link.dart';
import '../services/deep_link_service.dart';

final deepLinkServiceProvider = Provider<DeepLinkService>(
  (ref) => DeepLinkService(),
);

/// The link that launched the app, if any. [appDeepLinkProvider] opens it.
final initialLinkProvider = FutureProvider<Uri?>((ref) async {
  try {
    return await ref.watch(deepLinkServiceProvider).getInitialLink();
  } on Exception catch (error) {
    debugPrint('Could not read the launch link: $error');
    return null;
  }
}, retry: (_, _) => null);

/// App-lifecycle hook: applies incoming `/try` deep links by seeding the lookup
/// pad and tonality. Watched once near the app root. The stream also delivers
/// the link that launched the app, once something listens.
final appDeepLinkProvider = Provider<void>((ref) {
  final service = ref.watch(deepLinkServiceProvider);

  ref.listen(lookupActiveProvider, (_, active) {
    if (active) return;
    // Lands between provider passes, since live notes can close the pad.
    scheduleMicrotask(() {
      if (!ref.mounted || ref.read(lookupActiveProvider)) return;
      ref
          .read(selectedTonalityProvider.notifier)
          .endPreview(TonalityPreview.sharedChord);
    });
  });

  void handle(Uri uri) {
    final seed = ChordLink.parse(uri);
    if (seed == null) return;

    // The linked reading only reproduces under the sharer's playing context;
    // the mode change is visible in the tonality bar badge and in Settings.
    unawaited(
      ref.read(playingContextProvider.notifier).setContext(seed.playingContext),
    );

    // The guide would go on giving instructions over the linked chord.
    ref.read(firstChordGuideActiveProvider.notifier).yieldToChord();

    // Open the pad and replace any prior selection with the linked notes.
    final lookup = ref.read(lookupModeProvider.notifier);
    lookup.enter();
    lookup.clear();
    // The link's key lasts as long as its chord is open.
    ref
        .read(selectedTonalityProvider.notifier)
        .preview(seed.tonality, TonalityPreview.sharedChord);
    for (final pc in seed.pitchClasses) {
      lookup.addNote(pc);
    }

    // A link may arrive while an Explore or Scale page sits atop the home
    // page; pop back to it so the seeded chord is actually visible.
    ref
        .read(appNavigatorKeyProvider)
        .currentState
        ?.popUntil((route) => route.isFirst);
  }

  final sub = service.uriLinkStream.listen(handle);
  ref.onDispose(sub.cancel);
});
