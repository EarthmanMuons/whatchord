import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/home/home.dart';

void main() {
  test('the explanation starts open and stays closed once closed', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    ProviderContainer launch() {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      return container;
    }

    final first = launch();
    expect(first.read(whyPanelOpenProvider), isTrue);
    await first.read(whyPanelOpenProvider.notifier).setOpen(open: false);

    expect(launch().read(whyPanelOpenProvider), isFalse);
  });
}
