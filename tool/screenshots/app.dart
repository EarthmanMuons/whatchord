// The app with a small server that shows one scene at a time, for
// capture.mjs to photograph on a simulator or emulator.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'stage.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  debugPrint = (String? message, {int? wrapWidth}) {};
  final app = ValueNotifier<Widget>(const SizedBox());
  // Each stage brings its own provider scope.
  // ignore: riverpod_lint/missing_provider_scope
  runApp(
    ValueListenableBuilder(valueListenable: app, builder: (_, app, _) => app),
  );

  Stage? stage;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8765);
  await for (final request in server) {
    final name = request.uri.pathSegments.lastOrNull;
    final response = request.response;
    try {
      if (scenes[name] case final scene?) {
        await SystemChrome.setPreferredOrientations([
          scene.landscape
              ? DeviceOrientation.landscapeLeft
              : DeviceOrientation.portraitUp,
        ]);
        final previous = stage;
        final next = stage = await Stage.open(
          LiveWidgetController(binding),
          look: scene.look,
          wait: Future<void>.delayed,
        );
        // Connected first, so no message about it covers the page.
        await next.connect();
        app.value = next.app;
        await binding.endOfFrame;
        previous?.dispose();
        await next.settle();
        await scene.run(next);
      } else if (name != 'info') {
        throw ArgumentError.value(name, 'scene');
      }
      final view = binding.platformDispatcher.views.first;
      final ratio = view.devicePixelRatio;
      response.write(
        jsonEncode({
          'width': view.physicalSize.width / ratio,
          'height': view.physicalSize.height / ratio,
          'ratio': ratio,
          'top': view.padding.top / ratio,
          'bottom': view.padding.bottom / ratio,
        }),
      );
    } catch (error, stack) {
      response
        ..statusCode = HttpStatus.internalServerError
        ..write('$error\n$stack');
    }
    await response.close();
  }
}
