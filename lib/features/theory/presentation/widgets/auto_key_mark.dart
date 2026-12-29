import 'package:material_ui/material_ui.dart';

/// The circled A beside a key that follows the playing.
class AutoKeyMark extends StatelessWidget {
  const AutoKeyMark({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      // Centers the capital itself, which sits low in its line.
      padding: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        'A',
        textScaler: TextScaler.noScaling,
        // The inherited symbol font would set the line's height and push the
        // letter down.
        style: TextStyle(
          fontFamily: 'Inter',
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}
