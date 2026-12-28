import 'package:flutter/widgets.dart';

import 'package:flutter_svg/flutter_svg.dart';

/// A quarter note with a plus: entering notes by hand.
class NoteAddIcon extends StatelessWidget {
  const NoteAddIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return SvgPicture.asset(
      'assets/glyphs/note_add.svg',
      width: theme.size,
      height: theme.size,
      colorFilter: ColorFilter.mode(theme.color!, BlendMode.srcIn),
    );
  }
}
