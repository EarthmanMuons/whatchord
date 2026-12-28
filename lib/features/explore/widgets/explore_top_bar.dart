import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum ExploreTab {
  chord('Chord'),
  scale('Scale');

  const ExploreTab(this.label);

  final String label;
}

class ExploreTopBar extends StatelessWidget {
  const ExploreTopBar({
    super.key,
    required this.toolbarHeight,
    required this.contentBottomInset,
    required this.horizontalInset,
    required this.tab,
    required this.onTabChanged,
  });

  final double toolbarHeight;
  final double contentBottomInset;
  final double horizontalInset;
  final ExploreTab tab;
  final ValueChanged<ExploreTab> onTabChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: 'Explore',
        child: SizedBox(
          width: double.infinity,
          height: toolbarHeight,
          child: Padding(
            padding: EdgeInsets.only(bottom: contentBottomInset),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // The back arrow lines up with the page, and the tabs center in
                // the bar whatever is beside them.
                final backInset = horizontalInset - 12;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: backInset,
                      child: IconButton(
                        tooltip: 'Back',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const BackButtonIcon(),
                      ),
                    ),
                    SizedBox(
                      width: math.min(
                        340,
                        constraints.maxWidth - 2 * (backInset + 52),
                      ),
                      child: _Tabs(tab: tab, onChanged: onTabChanged),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.tab, required this.onChanged});

  final ExploreTab tab;
  final ValueChanged<ExploreTab> onChanged;

  static const _inset = 4.0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // The bar is drawn slimmer than the 48 px that respond to a tap.
    return Stack(
      children: [
        Positioned.fill(
          top: _inset,
          bottom: _inset,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        Row(
          children: [
            for (final value in ExploreTab.values)
              Expanded(
                child: _Tab(
                  label: value.label,
                  selected: value == tab,
                  onTap: () => onChanged(value),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
            child: Material(
              color: selected ? cs.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.3),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: selected ? cs.onSurface : cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
