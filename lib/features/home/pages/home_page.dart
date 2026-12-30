import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/demo/demo.dart';
import 'package:whatchord_app/features/explore/explore.dart';
import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/key/key.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/links/links.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';
import 'package:whatchord_app/features/settings/settings.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../providers/full_screen_notifier.dart';
import '../widgets/chord_readout.dart';
import '../widgets/edge_to_edge_controller.dart';
import '../widgets/full_screen.dart';
import '../widgets/home_actions.dart';
import '../widgets/other_readings.dart';
import '../widgets/why_panel.dart';

/// As tall as its buttons' tap areas.
const _tonalityBarHeight = 48.0;

/// Reserve for the stacked buttons and notes above the keyboard, so growing
/// the keyboard keeps room for them.
const _stackedInputReserve = 120.0;

/// Room for the chord beside the buttons and notes on landscape phones, however
/// large the keyboard grows.
const _landscapeContentMinHeight = 128.0;

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  late final ProviderSubscription<MidiConnectionState> _midiSub;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_maybeStartGuide());
    });

    _midiSub = ref.listenManual(midiConnectionStateProvider, (prev, next) {
      if (!mounted) return;
      if (prev?.phase != MidiConnectionPhase.connected &&
          next.phase == MidiConnectionPhase.connected) {
        // A connected instrument is what the guide was standing in for.
        ref.read(firstChordGuideActiveProvider.notifier).end();

        final name = next.device?.displayName;
        final text = name != null ? 'MIDI connected: $name' : 'MIDI connected';

        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(text)));
      }
    });
  }

  @override
  void dispose() {
    _midiSub.close();
    super.dispose();
  }

  /// Starts the first-chord guide on the first launch, unless an instrument is
  /// already connected. A launch from a shared chord leaves it for next time.
  Future<void> _maybeStartGuide() async {
    if (!mounted || ref.read(guideSeenProvider)) return;
    final link = await ref.read(initialLinkProvider.future);
    if (!mounted || (link != null && ChordLink.parse(link) != null)) return;
    // One may also have arrived while waiting.
    if (ref.read(tonalityPreviewProvider) == TonalityPreview.sharedChord) {
      return;
    }

    unawaited(ref.read(guideSeenProvider.notifier).markSeen());
    final connected =
        ref.read(midiConnectionStateProvider).phase ==
        MidiConnectionPhase.connected;
    if (!connected) ref.read(firstChordGuideActiveProvider.notifier).start();
  }

  void _openMidiSettings() {
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const MidiSettingsPage())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fullScreen = ref.watch(fullScreenActiveProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final mq = MediaQuery.of(context);
        final config = resolveAppLayoutConfig(constraints);
        final isLandscape = config.isLandscape;

        // Keep the bar a touch taller than the 48px icons and bias the content
        // up, so the icons sit near the status bar with a little room below.
        final toolbarHeight = config.tightenForStatusBar
            ? kAndroidLandscapeToolbarHeight
            : kToolbarHeight;
        final toolbarBottomInset = config.tightenForStatusBar
            ? kAndroidLandscapeToolbarBottomInset
            : 0.0;

        final maxHorizontalCutout = isLandscape
            ? math.max(mq.viewPadding.left, mq.viewPadding.right)
            : 0.0;

        // Symmetric rail inset for top bar and tonality bar. Landscape draws
        // full-bleed horizontally, so add the largest system cutout inset.
        final horizontalInset = config.pageInset + maxHorizontalCutout;

        // The keyboard keeps its size when full screen hides the top bar.
        final keyboardRoom =
            constraints.maxHeight - toolbarHeight - mq.padding.top;

        return EdgeToEdgeController(
          hideBars: fullScreen,
          child: WakelockController(
            child: PopScope(
              canPop: !fullScreen,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) ref.read(fullScreenProvider.notifier).exit();
              },
              child: Scaffold(
                body: Stack(
                  children: [
                    Column(
                      children: [
                        FullScreenCollapse(
                          child: ColoredBox(
                            // Matches the key bar, so the two frame the chord.
                            color: cs.surfaceContainerLow,
                            child: SafeArea(
                              bottom: false, // only protect status bar
                              left:
                                  !isLandscape, // allow full-bleed in landscape
                              right: !isLandscape,
                              child: _HomeTopBar(
                                toolbarHeight: toolbarHeight,
                                contentBottomInset: toolbarBottomInset,
                                horizontalInset: horizontalInset,
                                onOpenMidiSettings: _openMidiSettings,
                              ),
                            ),
                          ),
                        ),

                        Expanded(
                          child: SafeArea(
                            top: false, // already handled above
                            bottom: false, // piano draws to bottom
                            left: !isLandscape,
                            right: !isLandscape,
                            child: config.isStacked
                                ? _HomeStacked(
                                    config: config,
                                    horizontalInset: horizontalInset,
                                    keyboardRoom: keyboardRoom,
                                  )
                                : _HomeLandscapePhone(
                                    config: config,
                                    horizontalInset: horizontalInset,
                                    keyboardRoom: keyboardRoom,
                                  ),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: FullScreenBar(
                        toolbarHeight: toolbarHeight,
                        horizontalInset: horizontalInset,
                        onOpenMidiSettings: _openMidiSettings,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeTopBar extends ConsumerWidget {
  const _HomeTopBar({
    required this.toolbarHeight,
    required this.contentBottomInset,
    required this.horizontalInset,
    required this.onOpenMidiSettings,
  });

  final double toolbarHeight;
  final double contentBottomInset;
  final double horizontalInset;
  final VoidCallback onOpenMidiSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guide = ref.watch(firstChordGuideProvider);
    final stage = demoGesturesEnabled ? _StageGestures(ref) : null;

    return SizedBox(
      height: toolbarHeight,
      child: Padding(
        padding: EdgeInsets.only(
          left: horizontalInset,
          right: horizontalInset - 12,
          bottom: contentBottomInset,
        ),
        child: Row(
          children: [
            Flexible(
              flex: 0,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth:
                      MediaQuery.sizeOf(context).width -
                      horizontalInset * 2 -
                      (guide != null ? 150 : 104),
                ),
                child: MidiStatusButton(
                  onPressed: () {
                    if (stage?.next() ?? false) return;
                    onOpenMidiSettings();
                  },
                  onLongPress: stage == null
                      ? null
                      : () => stage.toggle(DemoModeVariant.screenshot),
                ),
              ),
            ),
            Expanded(
              child: Semantics(
                header: true,
                namesRoute: true,
                label: 'What Chord',
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  excludeFromSemantics: true,
                  onTap: stage?.previous,
                  onLongPress: stage == null
                      ? null
                      : () => stage.toggle(DemoModeVariant.animation),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            if (guide != null)
              FadeIn(
                visible: !guide.canFinish,
                child: Tooltip(
                  message: 'Skip the guide',
                  excludeFromSemantics: true,
                  child: TextButton(
                    onPressed: ref
                        .read(firstChordGuideActiveProvider.notifier)
                        .end,
                    child: Text(
                      'Skip',
                      textScaler: MediaQuery.textScalerOf(context)
                          .clamp(maxScaleFactor: 1.6),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              )
            else
              const _ShareButton(),
            IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.tune),
              tooltip: 'Settings',
              onPressed: () => unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shares a website link to the current voicing via the native share sheet.
/// Shown once notes are played.
class _ShareButton extends ConsumerWidget {
  const _ShareButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sounding = ref.watch(
      soundingNotesProvider.select((notes) => notes.isNotEmpty),
    );
    final idle = ref.watch(playPromptVisibleProvider);

    return FadeIn(
      visible: sounding || !idle,
      dimmed: !sounding,
      child: IconButton(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: const Icon(Icons.ios_share),
        tooltip: 'Share chord',
        // The fade shows when it is out of use.
        disabledColor: Theme.of(context).colorScheme.onSurfaceVariant,
        onPressed: sounding ? () => _share(context, ref) : null,
      ),
    );
  }

  void _share(BuildContext context, WidgetRef ref) {
    // Read on demand, since choosing its key can take another analysis.
    final link = ref.read(shareLinkProvider);
    if (link == null) return;

    // Anchor the iPad popover to the button.
    final box = context.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    Rect? origin;
    if (box != null && overlay != null) {
      origin = Rect.fromPoints(
        box.localToGlobal(Offset.zero, ancestor: overlay),
        box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
      );
    }
    unawaited(shareChordLink(link, sharePositionOrigin: origin));
  }
}

/// Hidden app bar gestures for staging demos and screenshots, outside release
/// builds only. A long press on the connection starts the screenshots, where a
/// tap there moves on and a tap beside it goes back. A long press beside it
/// starts the animation.
class _StageGestures {
  const _StageGestures(this._ref);

  final WidgetRef _ref;

  bool get _staging =>
      _ref.read(demoModeProvider) &&
      _ref.read(demoModeVariantProvider) == DemoModeVariant.screenshot;

  void toggle(DemoModeVariant variant) {
    final enabled = _ref.read(demoModeProvider);
    _ref
        .read(demoModeProvider.notifier)
        .setEnabledFor(
          enabled: !enabled,
          variant: enabled ? _ref.read(demoModeVariantProvider) : variant,
        );
    unawaited(HapticFeedback.lightImpact());
  }

  bool next() => _step((sequence) => sequence.next());

  bool previous() => _step((sequence) => sequence.prev());

  bool _step(void Function(DemoSequenceNotifier sequence) move) {
    if (!_staging) return false;
    move(_ref.read(demoSequenceProvider.notifier));
    _ref.read(demoModeProvider.notifier).applyCurrentStep();
    return true;
  }
}

class _HomeLandscapePhone extends ConsumerWidget {
  const _HomeLandscapePhone({
    // ignore: unused_element_parameter
    super.key,
    required this.config,
    required this.horizontalInset,
    required this.keyboardRoom,
  });
  final AppLayoutConfig config;
  final double horizontalInset;

  /// Height shared by the keyboard and the content above it.
  final double keyboardRoom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final highlightedNotes = ref.watch(liveSoundingNoteNumbersProvider);
    final impliedNotes = ref.watch(impliedRootNoteNumbersProvider);
    final lookupActive = ref.watch(lookupActiveProvider);
    final guiding = ref.watch(firstChordGuideActiveProvider);

    return Column(
      children: [
        Flexible(
          fit: FlexFit.loose,
          child: FullScreenSwitcher(
            config: config,
            horizontalInset: horizontalInset,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  // The symbol's line brings its own space above.
                  padding: EdgeInsets.fromLTRB(
                    horizontalInset,
                    2,
                    horizontalInset,
                    8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 7, child: ChordReadout(config: config)),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomLeft,
                                child: SingleChildScrollView(
                                  primary: false,
                                  child: OtherReadings(config: config),
                                ),
                              ),
                            ),
                            HomeActions(config: config),
                            // Leaves the names above it room to grow.
                            MediaQuery.withClampedTextScaling(
                              maxScaleFactor: 1.4,
                              child: InputDisplay(
                                padding: EdgeInsets.zero,
                                visualScaleMultiplier:
                                    config.inputDisplayVisualScale,
                                showModeToggle: !guiding,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 4,
                  right: horizontalInset - 12,
                  child: const FullScreenButton(),
                ),
              ],
            ),
          ),
        ),
        ResizableKeyboardArea(
          config: config,
          maxKeyboardHeight: maxKeyboardHeightForLayout(
            availableHeight: keyboardRoom,
            isLandscape: true,
            minContent: _landscapeContentMinHeight,
            reservedChrome: _tonalityBarHeight + 1, // bar + divider
          ),
          highlightedNotes: highlightedNotes,
          impliedNotes: impliedNotes,
          overlay: _LookupOverlay(active: lookupActive),
          openOverlayHeight: lookupActive ? LookupPad.minHeight(context) : null,
          hasTonalityBar: true,
          topBar: FullScreenCollapse(
            child: TonalityBar(
              height: _tonalityBarHeight,
              horizontalInset: horizontalInset,
              textScaleMultiplier: config.tonalityBarTextScale,
              onScaleDegreesTap: () =>
                  Navigator.of(context)
                      .push(ExplorePage.route(tab: ExploreTab.scale)),
            ),
          ),
        ),
      ],
    );
  }
}

/// The page everywhere but landscape phones, with the chord above its buttons.
/// Tablets also explain the chord, beside it in landscape and below it in
/// portrait.
class _HomeStacked extends ConsumerWidget {
  const _HomeStacked({
    // ignore: unused_element_parameter
    super.key,
    required this.config,
    required this.horizontalInset,
    required this.keyboardRoom,
  });
  final AppLayoutConfig config;
  final double horizontalInset;

  /// Height shared by the keyboard and the content above it.
  final double keyboardRoom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final highlightedNotes = ref.watch(liveSoundingNoteNumbersProvider);
    final impliedNotes = ref.watch(impliedRootNoteNumbersProvider);
    final lookupActive = ref.watch(lookupActiveProvider);
    final guiding = ref.watch(firstChordGuideActiveProvider);
    final panelOpen = showsWhyPanel(ref, config);
    final panelBeside = panelOpen && config.isLandscape;
    final panelBelow = panelOpen && !config.isLandscape;
    final cs = Theme.of(context).colorScheme;

    final sides = EdgeInsets.symmetric(horizontal: horizontalInset);
    final readout = Padding(
      padding: sides,
      child: ChordReadout(
        // Without the panel, tablets have room for a chord to read from afar.
        config: config.isRoomy && !panelOpen
            ? config.copyWith(chordSymbolSize: config.chordSymbolSize * 1.25)
            : config,
      ),
    );

    return LayoutBuilder(
      builder: (context, bodyConstraints) {
        return Column(
          children: [
            Expanded(
              child: FullScreenSwitcher(
                config: config,
                horizontalInset: horizontalInset,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                readout,
                                Positioned(
                                  top: 4,
                                  right: horizontalInset - 12,
                                  child: const FullScreenButton(),
                                ),
                              ],
                            ),
                          ),
                          if (panelBelow) ...[
                            Padding(
                              padding: sides,
                              child: const Divider(height: 1),
                            ),
                            Expanded(
                              flex: 4,
                              child: WhyPanel(
                                color: cs.surface,
                                horizontalPadding: sides,
                                columns: 2,
                              ),
                            ),
                          ],
                          Padding(
                            padding: sides,
                            child: HomeActions(config: config),
                          ),
                          InputDisplay(
                            padding: EdgeInsets.fromLTRB(
                              horizontalInset,
                              4,
                              horizontalInset,
                              8,
                            ),
                            visualScaleMultiplier:
                                config.inputDisplayVisualScale,
                            showModeToggle: !guiding,
                          ),
                        ],
                      ),
                    ),
                    if (panelBeside)
                      SizedBox(
                        width: (bodyConstraints.maxWidth * 0.34).clamp(
                          300.0,
                          460.0,
                        ),
                        child: WhyPanel(
                          color: cs.surfaceContainerLow,
                          horizontalPadding: EdgeInsets.only(
                            left: 28,
                            right: horizontalInset,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ResizableKeyboardArea(
              config: config,
              maxKeyboardHeight: maxKeyboardHeightForLayout(
                availableHeight: keyboardRoom,
                isLandscape: config.isLandscape,
                // Tonality bar + 1px felt line, plus the buttons and notes
                // above.
                reservedChrome:
                    _tonalityBarHeight +
                    kPianoSeparatorLineHeight +
                    1 +
                    _stackedInputReserve,
                minContent:
                    stackedReadoutMinHeight(config) * (panelBelow ? 1.8 : 1),
              ),
              highlightedNotes: highlightedNotes,
              impliedNotes: impliedNotes,
              overlay: _LookupOverlay(active: lookupActive),
              openOverlayHeight: lookupActive
                  ? LookupPad.minHeight(context)
                  : null,
              hasTonalityBar: true,
              topBar: FullScreenCollapse(
                child: TonalityBar(
                  height: _tonalityBarHeight,
                  horizontalInset: horizontalInset,
                  textScaleMultiplier: config.tonalityBarTextScale,
                  showAllDegrees: config.isRoomy,
                  onScaleDegreesTap: () =>
                      Navigator.of(context)
                          .push(ExplorePage.route(tab: ExploreTab.scale)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Lookup pad overlay. The keyboard stays mounted underneath; the pad slides
/// down from above to cover it (and back up to reveal it). Keeping the keyboard
/// mounted means it never re-centers on the toggle. Sized by the keyboard area
/// it fills.
class _LookupOverlay extends ConsumerWidget {
  const _LookupOverlay({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IgnorePointer(
      ignoring: !active,
      child: AnimatedSlide(
        offset: active ? Offset.zero : const Offset(0, -1),
        duration: Motion.of(context).travel(const Duration(milliseconds: 260)),
        curve: Curves.easeOutCubic,
        child: LookupPad(
          nextPitchClass: ref.watch(
            firstChordGuideProvider.select((guide) => guide?.nextPitchClass),
          ),
        ),
      ),
    );
  }
}
