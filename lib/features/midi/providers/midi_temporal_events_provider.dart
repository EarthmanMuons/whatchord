import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/features/input/models/input_temporal_event.dart';

import 'midi_input_notifier.dart';

/// The connected device's playing as ordered events, opening with a snapshot.
final midiTemporalEventsProvider =
    Provider.autoDispose<Stream<InputTemporalEvent>>((ref) {
      // A single-subscription controller buffers the opening snapshot until
      // the selected input StreamProvider subscribes, so nothing falls between
      // reading the state and attaching the listener.
      final controller = StreamController<InputTemporalEvent>(sync: true);
      final input = ref.watch(midiInputProvider.notifier);

      controller.add(input.snapshot());
      final subscription = input.watchEvents().listen(controller.add);

      ref.onDispose(() async {
        await subscription.cancel();
        await controller.close();
      });
      return controller.stream;
    });
