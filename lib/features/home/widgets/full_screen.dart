import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/key/key.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../providers/full_screen_notifier.dart';
import 'chord_readout.dart';
import 'full_screen_flight.dart';
import 'other_readings.dart';

/// The bars, the chord, and the fades all keep the same time.
const _changeDuration = Duration(milliseconds: 360);
const _changeCurve = Curves.easeInOutCubic;

/// Swaps the main page's usual content for full screen. Spreading two fingers
/// opens it and pinching closes it, on everything but the piano, where they
/// change the width of the keys.
class FullScreenSwitcher extends ConsumerStatefulWidget {
  const FullScreenSwitcher({
    super.key,
    required this.config,
    required this.horizontalInset,
    required this.child,
  });

  final AppLayoutConfig config;
  final double horizontalInset;
  final Widget child;

  @override
  ConsumerState<FullScreenSwitcher> createState() => _FullScreenSwitcherState();
}

class _FullScreenSwitcherState extends ConsumerState<FullScreenSwitcher>
    with SingleTickerProviderStateMixin {
  static const _spread = 1.25;
  static const _pinch = 0.8;

  /// Whether the current gesture has already switched the view.
  bool _spent = false;

  late final _controller = AnimationController(
    vsync: this,
    duration: _changeDuration,
    value: ref.read(fullScreenActiveProvider) ? 1 : 0,
  )..addStatusListener((_) => setState(() {}));

  // The page's own buttons are gone before the rest of full screen comes.
  late final _pageFade = _controller.drive(
    Tween(
      begin: 1.0,
      end: 0.0,
    ).chain(CurveTween(curve: const Interval(0, 0.45))),
  );
  late final _fullFade = _controller.drive(
    CurveTween(curve: const Interval(0.4, 1)),
  );
  late final _flight = FullScreenFlight(
    progress: _controller.drive(CurveTween(curve: _changeCurve)),
    fade: _fullFade,
  );

  /// Escape leaves full screen, and Tab brings up the bar to move through.
  bool _onKeyEvent(KeyEvent event) {
    if (event is KeyUpEvent ||
        !ref.read(fullScreenActiveProvider) ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return false;
    }

    final notifier = ref.read(fullScreenProvider.notifier);
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      notifier.exit();
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.tab) {
      final wasVisible = _barVisible(context, ref.read);
      notifier.showBar();
      // Starts at the way out, which only now exists to be moved to.
      if (!wasVisible) {
        final exit = ref.read(_exitFocusProvider);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) exit.requestFocus();
        });
      }
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
    ref.listenManual(fullScreenActiveProvider, (_, active) {
      unawaited(active ? _controller.forward() : _controller.reverse());
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    _controller.dispose();
    super.dispose();
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_spent || details.pointerCount < 2) return;

    final notifier = ref.read(fullScreenProvider.notifier);
    final active = ref.read(fullScreenActiveProvider);
    if (!active &&
        details.scale > _spread &&
        ref.read(fullScreenAvailableProvider)) {
      notifier.enter();
    } else if (active && details.scale < _pinch) {
      notifier.exit();
    } else {
      return;
    }
    _spent = true;
    unawaited(HapticFeedback.selectionClick());
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(fullScreenActiveProvider);
    _flight.enabled = !Motion.of(context).reduced;

    // Each view is only there while some of it can be seen.
    final showPage = !active || !_controller.isCompleted;
    final showFull = active || !_controller.isDismissed;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onScaleStart: (_) => _spent = false,
      onScaleUpdate: _onScaleUpdate,
      onTap: active ? ref.read(fullScreenProvider.notifier).toggleBar : null,
      child: FullScreenFlightArea(
        flight: _flight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (showPage)
              _view(
                key: const ValueKey('page'),
                current: !active,
                inFullScreen: false,
                child: FadeTransition(opacity: _pageFade, child: widget.child),
              ),
            if (showFull)
              _view(
                key: const ValueKey('full'),
                current: active,
                inFullScreen: true,
                child: _FullScreenReadout(
                  config: widget.config,
                  horizontalInset: widget.horizontalInset,
                  fade: _fullFade,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _view({
    required Key key,
    required bool current,
    required bool inFullScreen,
    required Widget child,
  }) => IgnorePointer(
    key: key,
    ignoring: !current,
    child: ExcludeFocus(
      excluding: !current,
      child: ExcludeSemantics(
        excluding: !current,
        child: FullScreenFlightScope(
          flight: _flight,
          inFullScreen: inFullScreen,
          child: child,
        ),
      ),
    ),
  );
}

/// Folds [child] away upward, for the bars full screen hides.
class FullScreenCollapse extends ConsumerWidget {
  const FullScreenCollapse({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collapsed = ref.watch(fullScreenActiveProvider);

    return TweenAnimationBuilder<double>(
      tween: Tween(end: collapsed ? 0 : 1),
      duration: Motion.of(context).travel(_changeDuration),
      curve: _changeCurve,
      builder: (context, factor, child) => ClipRect(
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: factor,
          child: child,
        ),
      ),
      child: IgnorePointer(
        ignoring: collapsed,
        child: ExcludeFocus(
          excluding: collapsed,
          child: ExcludeSemantics(excluding: collapsed, child: child),
        ),
      ),
    );
  }
}

/// Opens full screen. It shows only with the opening prompt, clear of chords.
class FullScreenButton extends ConsumerWidget {
  const FullScreenButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => FadeIn(
    // Comes in along with the words beside the note entry button.
    afterPause: true,
    visible:
        ref.watch(playPromptVisibleProvider) &&
        ref.watch(fullScreenAvailableProvider),
    child: IconButton(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      // Lighter than the other buttons, being the least needed.
      icon: const Icon(Icons.open_in_full, size: 22),
      color: Theme.of(context).colorScheme.onSurfaceVariant
          .withValues(alpha: 0.65),
      tooltip: 'Full screen',
      onPressed: ref.read(fullScreenProvider.notifier).enter,
    ),
  );
}

/// Whether full screen's bar stays, for someone who cannot tap to bring it back.
bool _barStays(BuildContext context) =>
    MediaQuery.accessibleNavigationOf(context);

bool _barVisible(
  BuildContext context,
  T Function<T>(ProviderListenable<T>) read,
) =>
    read(fullScreenBarVisibleProvider) ||
    (read(fullScreenActiveProvider) && _barStays(context));

final _exitFocusProvider = Provider<FocusNode>((ref) {
  final node = FocusNode(debugLabel: 'Exit full screen');
  ref.onDispose(node.dispose);
  return node;
});

/// The connection and the way out, over the top of full screen.
class FullScreenBar extends ConsumerWidget {
  const FullScreenBar({
    super.key,
    required this.toolbarHeight,
    required this.horizontalInset,
    required this.onOpenMidiSettings,
  });

  final double toolbarHeight;
  final double horizontalInset;
  final VoidCallback onOpenMidiSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = _barVisible(context, ref.watch);

    final hidden = ref.watch(fullScreenActiveProvider) && !visible;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        // A way out by name for Voice Control, which cannot tap for the bar.
        if (hidden)
          Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(
                left: horizontalInset,
                top: MediaQuery.viewPaddingOf(context).top,
              ),
              child: Semantics(
                container: true,
                button: true,
                label: 'Exit full screen',
                onTap: ref.read(fullScreenProvider.notifier).exit,
                child: const SizedBox.square(dimension: 48),
              ),
            ),
          ),
        ClipRect(
          // Leaves room for the shadow below the bar.
          clipper: const _BarClipper(),
          child: AnimatedSwitcher(
            duration: Motion.of(context)
                .travel(const Duration(milliseconds: 260)),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => SlideTransition(
              position: Tween(
                begin: const Offset(0, -1.1),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
            child: visible
                ? Focus(
                    canRequestFocus: false,
                    skipTraversal: true,
                    onFocusChange: ref
                        .read(fullScreenProvider.notifier)
                        .holdBar,
                    child: _bar(context, ref),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _bar(BuildContext context, WidgetRef ref) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      elevation: 3,
      child: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.viewPaddingOf(context).top,
          left: horizontalInset,
          right: math.max(0, horizontalInset - 12),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: toolbarHeight),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: MidiStatusButton(onPressed: onOpenMidiSettings),
                ),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                focusNode: ref.watch(_exitFocusProvider),
                onPressed: ref.read(fullScreenProvider.notifier).exit,
                style: TextButton.styleFrom(minimumSize: const Size.square(48)),
                icon: const Icon(Icons.close_fullscreen, size: 20),
                label: Text(
                  'Exit full screen',
                  maxLines: 1,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.3),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarClipper extends CustomClipper<Rect> {
  const _BarClipper();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, 0, size.width, size.height + 12);

  @override
  bool shouldReclip(_BarClipper oldClipper) => false;
}

class _FullScreenReadout extends ConsumerWidget {
  const _FullScreenReadout({
    required this.config,
    required this.horizontalInset,
    required this.fade,
  });

  final AppLayoutConfig config;
  final double horizontalInset;
  final Animation<double> fade;

  static const _gap = 6.0;

  /// Larger than usual where there is room, to read from across one.
  double get _textBoost => config.isRoomy ? 1.5 : 1.1;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(heldIdentityDisplayProvider);
    final beside = !config.isStacked;
    final keyScale = config.isRoomy ? 1.3 : 1.0;
    // A bar that only visits may cover the page, but one that stays may not.
    final barHeight = !_barStays(context)
        ? 0.0
        : config.tightenForStatusBar
        ? kAndroidLandscapeToolbarHeight
        : kToolbarHeight;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalInset,
        MediaQuery.viewPaddingOf(context).top + barHeight + 4,
        horizontalInset,
        beside ? 8 : 16,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: FadeTransition(
              opacity: fade,
              child: KeyCaption(textScaleMultiplier: keyScale),
            ),
          ),
          // Empty between songs: the opening prompt would only distract here.
          if (identity != null) _chord(context, ref, identity),
          // Below the key, and above the chord so that it takes taps.
          Positioned(
            top: KeyCaption.height * keyScale,
            right: 0,
            child: LatchedPedal(
              visualScaleMultiplier: config.inputDisplayVisualScale,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chord(BuildContext context, WidgetRef ref, IdentityDisplay identity) {
    final other = ref.watch(displayedAlternativeCandidatesProvider).firstOrNull;
    final spoken = ref.watch(spokenIdentityProvider);
    final latched = ref.watch(pedalLatchedProvider);
    final scaler = readoutTextScaler(context);
    final cs = Theme.of(context).colorScheme;
    final textScale = config.readoutTextScale * _textBoost;
    final beside = !config.isStacked;

    final otherName = other == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FullScreenFlightText(
                id: FullScreenText.or,
                child: Text(
                  'or',
                  textScaler: scaler,
                  style: Theme.of(context).textTheme.titleMedium!.copyWith(
                    fontSize: 18 * textScale,
                    fontWeight: FontWeight.w400,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(width: 10 * _textBoost),
              Flexible(
                child: FullScreenFlightText(
                  id: FullScreenText.other,
                  child: Text.rich(
                    otherNameSpan(context, ref, other, size: 28 * textScale),
                    maxLines: 1,
                    textScaler: scaler,
                  ),
                ),
              ),
            ],
          );

    final otherHeight = scaler.scale(28 * textScale).ceilToDouble();
    // A short page keeps to one line below the symbol, so it can grow.
    final details = beside
        ? SizedBox(
            // Room for the other name, so the first holds still without it.
            height: otherHeight,
            child: Row(
              children: [
                Expanded(
                  child: FullScreenFlightText(
                    id: FullScreenText.name,
                    child: IdentityName(
                      identity,
                      config: config,
                      scale: _textBoost,
                      maxLines: 1,
                    ),
                  ),
                ),
                if (otherName != null) ...[
                  const SizedBox(width: 24),
                  otherName,
                ],
              ],
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FullScreenFlightText(
                id: FullScreenText.name,
                child: IdentityName(
                  identity,
                  config: config,
                  scale: _textBoost,
                  maxLines: 2,
                ),
              ),
              const SizedBox(height: 8),
              ?otherName,
            ],
          );
    // Reserved whatever the chord, so the symbol holds still.
    final detailsHeight =
        scaler.scale(20 * textScale) * 1.25 * (beside ? 1 : 2) +
        (beside ? 8 : 8 + otherHeight);

    return Semantics(
      container: true,
      excludeSemantics: true,
      liveRegion: spoken != null,
      label: (spoken ?? identity).semanticLabel,
      value: [
        ?spoken?.secondaryLabel?.replaceAll(' · ', ', '),
        // The spoken chord waits to settle, and its other name is not kept.
        if (other != null && identical(spoken, identity))
          'or ${spokenOtherName(ref, other)}',
      ].join(', '),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = fullScreenSymbolSize(
            width: constraints.maxWidth,
            height: constraints.maxHeight - detailsHeight - _gap,
            isLandscape: config.isLandscape,
          );
          final heroHeight = size * 1.02;
          final spare = math.max(
            0.0,
            constraints.maxHeight - heroHeight - _gap - detailsHeight,
          );
          return SingleChildScrollView(
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            clipBehavior: Clip.none,
            padding: EdgeInsets.only(top: spare * (beside ? 1 : 0.5)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: heroHeight,
                  // Short pages have the pedal's mark beside the chord.
                  padding: EdgeInsets.only(right: beside && latched ? 64 : 0),
                  // Large letters carry space on their left. Lines them up with
                  // the name below.
                  child: Transform.translate(
                    offset: Offset(size * -0.025, 0),
                    child: FullScreenFlightText(
                      id: FullScreenText.symbol,
                      child: IdentitySymbol(identity, size: size),
                    ),
                  ),
                ),
                const SizedBox(height: _gap),
                details,
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Full screen's symbol size: as tall as fits, but no larger than lets most
/// names keep it, so the size stays steady from chord to chord.
double fullScreenSymbolSize({
  required double width,
  required double height,
  required bool isLandscape,
}) => math.max(40, math.min(height / 1.02, width * (isLandscape ? 0.3 : 0.45)));
