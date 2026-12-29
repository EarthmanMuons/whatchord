import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/core.dart';

import '../models/sounding_note.dart';
import 'sounding_notes_provider.dart';

/// App-lifecycle hook: playing keeps the screen from going black, and wakes it,
/// whichever page is showing. Watched once near the app root.
final appInputActivityProvider = Provider<void>((ref) {
  ref.listen<List<SoundingNote>>(soundingNotesProvider, (previous, next) {
    if (listEquals(previous ?? const [], next)) return;
    ref.read(appActivityProvider.notifier).markActivity(AppActivitySource.midi);
  });
});
