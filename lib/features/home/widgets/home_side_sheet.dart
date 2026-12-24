import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/layout/layout.dart';

bool useHomeSideSheet(BuildContext context) {
  final sizeClass = windowSizeClassForSize(MediaQuery.sizeOf(context));
  return sizeClass != WindowSizeClass.compact;
}

Future<T?> showHomeSideSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String barrierLabel = 'Dismiss',
}) {
  final sizeClass = windowSizeClassForSize(MediaQuery.sizeOf(context));

  return showAdaptiveSideSheet<T>(
    context: context,
    barrierLabel: barrierLabel,
    dismissibleKey: 'home_side_sheet',
    config: _configFor(sizeClass),
    builder: builder,
  );
}

AdaptiveSideSheetConfig _configFor(WindowSizeClass sizeClass) {
  return switch (sizeClass) {
    WindowSizeClass.compact => const AdaptiveSideSheetConfig(
      widthFactor: 0.9,
      minWidth: 320,
      maxWidth: 480,
      portraitHeightFactor: 0.92,
      landscapeHeightFactor: 0.94,
      minHeight: 320,
      verticalMargin: 8,
    ),
    WindowSizeClass.medium => const AdaptiveSideSheetConfig(
      widthFactor: 0.48,
      minWidth: 360,
      maxWidth: 540,
      portraitHeightFactor: 0.78,
      landscapeHeightFactor: 0.88,
      minHeight: 340,
      verticalMargin: 10,
    ),
    WindowSizeClass.expanded => const AdaptiveSideSheetConfig(
      widthFactor: 0.42,
      minWidth: 400,
      maxWidth: 620,
      portraitHeightFactor: 0.82,
      landscapeHeightFactor: 0.9,
      minHeight: 360,
      verticalMargin: 12,
    ),
  };
}
