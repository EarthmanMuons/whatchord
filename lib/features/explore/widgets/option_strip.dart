import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';

import '../services/option_slide.dart';

class StripOption {
  const StripOption({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onSelected,
    this.detail,
  });

  final String label;

  /// A quieter second line.
  final String? detail;
  final String semanticLabel;
  final bool selected;

  /// Null when the option is not available.
  final VoidCallback? onSelected;
}

/// Called at both ends of a slide, so the owner can start each step from the
/// same value.
class SlideCallbacks {
  const SlideCallbacks({required this.onStart, required this.onEnd});

  final VoidCallback onStart;
  final VoidCallback onEnd;
}

/// A group of options. With [slide] they share one soft strip and the choice
/// follows the finger. Without it they are separate buttons to tap, for groups
/// where several can be on at once.
class OptionStrip extends StatefulWidget {
  const OptionStrip({
    super.key,
    required this.options,
    this.slide,
    this.minOptionWidth = 64,
  });

  final List<StripOption> options;
  final SlideCallbacks? slide;

  /// Options wrap onto more rows rather than get narrower than this.
  final double minOptionWidth;

  @override
  State<OptionStrip> createState() => _OptionStripState();
}

class _OptionStripState extends State<OptionStrip> {
  final _gridKey = GlobalKey();
  int? _pointer;

  void _choose(StripOption option) {
    if (option.selected && widget.slide != null) return;
    final onSelected = option.onSelected;
    if (onSelected == null) return;
    unawaited(HapticFeedback.selectionClick());
    onSelected();
  }

  void _slideTo(Offset global, int columns) {
    final box = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final index = nearestOption(
      box.globalToLocal(global),
      size: box.size,
      columns: columns,
      count: widget.options.length,
    );
    _choose(widget.options[index]);
  }

  void _endSlide(int pointer) {
    if (pointer != _pointer) return;
    _pointer = null;
    widget.slide?.onEnd();
  }

  @override
  void dispose() {
    if (_pointer != null) widget.slide?.onEnd();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    final slide = widget.slide;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = optionColumns(
          width: constraints.maxWidth,
          count: widget.options.length,
          minWidth: widget.minOptionWidth * scaler.scale(1),
          // Buttons keep a common size however few there are.
          atLeast: slide == null ? 4 : 1,
        );
        final rows = (widget.options.length / columns).ceil();

        final grid = Column(
          key: _gridKey,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var row = 0; row < rows; row++)
              Row(
                children: [
                  for (var column = 0; column < columns; column++)
                    Expanded(
                      child: switch (row * columns + column) {
                        final index when index < widget.options.length =>
                          _OptionButton(
                            option: widget.options[index],
                            filledAtRest: slide == null,
                            textScaler: scaler,
                            onTap: () => _choose(widget.options[index]),
                          ),
                        _ => const SizedBox.shrink(),
                      },
                    ),
                ],
              ),
          ],
        );
        if (slide == null) return grid;

        return RawGestureDetector(
          // Claims the touch at once, so sliding never scrolls the page.
          gestures: {
            EagerGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                  EagerGestureRecognizer.new,
                  (_) {},
                ),
          },
          child: Listener(
            onPointerDown: (event) {
              if (_pointer != null) return;
              _pointer = event.pointer;
              slide.onStart();
              _slideTo(event.position, columns);
            },
            onPointerMove: (event) {
              if (event.pointer == _pointer) _slideTo(event.position, columns);
            },
            onPointerUp: (event) => _endSlide(event.pointer),
            onPointerCancel: (event) => _endSlide(event.pointer),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cs.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: grid,
            ),
          ),
        );
      },
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.option,
    required this.filledAtRest,
    required this.textScaler,
    required this.onTap,
  });

  final StripOption option;
  final bool filledAtRest;
  final TextScaler textScaler;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = option.onSelected != null;
    final color = option.selected
        ? cs.primary
        : filledAtRest
        ? cs.secondaryContainer
        : cs.secondaryContainer.withValues(alpha: 0);
    final ink = option.selected ? cs.onPrimary : cs.onSurface;
    final style = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: enabled ? ink : ink.withValues(alpha: 0.32));

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: option.selected,
      label: option.semanticLabel,
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(10),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onTap : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          option.label,
                          maxLines: 1,
                          textScaler: textScaler,
                          style: style?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            height: option.detail == null ? null : 1.2,
                          ),
                        ),
                        if (option.detail case final detail?)
                          Text(
                            detail,
                            maxLines: 1,
                            textScaler: textScaler,
                            style: style?.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              height: 1.2,
                              color: option.selected
                                  ? null
                                  : cs.onSurfaceVariant,
                            ),
                          ),
                      ],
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
