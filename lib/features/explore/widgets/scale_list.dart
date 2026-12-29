import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

import '../models/scale_menu.dart';

/// Every scale under the heading of its family, opened at the current one.
class ScaleList extends StatefulWidget {
  const ScaleList({super.key, required this.selected, required this.onChanged});

  final ScaleMenuEntry selected;
  final ValueChanged<ScaleMenuEntry> onChanged;

  @override
  State<ScaleList> createState() => _ScaleListState();
}

class _ScaleListState extends State<ScaleList> {
  static const _revealed = 'revealedScale';

  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _selectedKey.currentContext;
      if (!mounted || row == null) return;
      // Once per scale, so that coming back keeps the place in the list.
      final last = PageStorage.of(context)
          .readState(context, identifier: _revealed);
      if (last == widget.selected) return;
      _remember();
      unawaited(Scrollable.ensureVisible(row, alignment: 0.5));
    });
  }

  @override
  void didUpdateWidget(ScaleList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected) _remember();
  }

  void _remember() =>
      PageStorage.of(context)
          .writeState(context, widget.selected, identifier: _revealed);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final section in ScaleSection.values) ...[
          SizedBox(height: section == ScaleSection.values.first ? 4 : 20),
          _Heading(section.title),
          for (final entry in section.entries) ...[
            Container(height: 1, color: cs.outlineVariant),
            _ScaleRow(
              key: entry == widget.selected ? _selectedKey : null,
              label: entry.label,
              selected: entry == widget.selected,
              onTap: () => widget.onChanged(entry),
            ),
          ],
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontSize: 15,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class _ScaleRow extends StatelessWidget {
  const _ScaleRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? SelectionColors.selectedRow(cs) : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: MediaQuery.textScalerOf(context)
                          .clamp(maxScaleFactor: 1.4),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected
                            ? SelectionColors.selectedRowText(cs)
                            : cs.onSurface,
                      ),
                    ),
                  ),
                  if (selected) Icon(Icons.check, size: 20, color: cs.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
