import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/features/piano/piano.dart';

enum WindowSizeClass { compact, medium, expanded }

const _compactVisibleWhiteKeyCount = 21;
const _fullKeyboardWhiteKeyCount = PianoGeometry.fullKeyboardWhiteKeyCount;
const _keyboardLowestMidiNote = 21; // A0
const _adaptiveMinWhiteKeyWidth = 18.0;

const _mediumReadoutTextScale = 1.15;
const _expandedReadoutTextScale = 1.3;
const _mediumInputDisplayVisualScale = 1.15;
const _expandedInputDisplayVisualScale = 1.28;
const _mediumTonalityBarTextScale = 1.1;
const _expandedTonalityBarTextScale = 1.18;
const _mediumMiddleCLabelTextScale = 1.12;
const _expandedMiddleCLabelTextScale = 1.2;

@immutable
class AppLayoutConfig {
  final WindowSizeClass sizeClass;
  final bool isLandscape;

  bool get tightenForStatusBar =>
      isLandscape && defaultTargetPlatform == TargetPlatform.android;

  /// Whether there is room beside the essentials for extra context.
  bool get isRoomy => sizeClass != WindowSizeClass.compact;

  /// Whether the chord sits above its other names and buttons. Only landscape
  /// phones, which are short, put them side by side.
  bool get isStacked => !isLandscape || isRoomy;

  // Readout

  /// Space between the page content and the side of the safe area.
  final double pageInset;

  /// Size of the main chord symbol. Most names fit at this size; longer ones
  /// step down or break onto a second line within the same height.
  final double chordSymbolSize;
  final double readoutTextScale;
  final double inputDisplayVisualScale;
  final double tonalityBarTextScale;
  final double middleCLabelTextScale;

  // Keyboard
  final int whiteKeyCount;
  final double whiteKeyAspectRatio;
  final int firstMidiNote;

  const AppLayoutConfig({
    required this.sizeClass,
    required this.isLandscape,
    required this.pageInset,
    required this.chordSymbolSize,
    required this.readoutTextScale,
    required this.inputDisplayVisualScale,
    required this.tonalityBarTextScale,
    required this.middleCLabelTextScale,
    required this.whiteKeyCount,
    this.whiteKeyAspectRatio = 7.0,
    required this.firstMidiNote,
  });

  AppLayoutConfig copyWith({double? chordSymbolSize, int? whiteKeyCount}) =>
      AppLayoutConfig(
        sizeClass: sizeClass,
        isLandscape: isLandscape,
        pageInset: pageInset,
        chordSymbolSize: chordSymbolSize ?? this.chordSymbolSize,
        readoutTextScale: readoutTextScale,
        inputDisplayVisualScale: inputDisplayVisualScale,
        tonalityBarTextScale: tonalityBarTextScale,
        middleCLabelTextScale: middleCLabelTextScale,
        whiteKeyCount: whiteKeyCount ?? this.whiteKeyCount,
        whiteKeyAspectRatio: whiteKeyAspectRatio,
        firstMidiNote: firstMidiNote,
      );
}

/// Largest height the resizable keyboard may occupy in the current layout.
///
/// [availableHeight] is the body region shared by the page content and the
/// keyboard. [reservedChrome] is the height of everything the keyboard region
/// stacks above the keys (e.g. a tonality bar + divider) plus any sibling chrome
/// outside the region that must keep its space (e.g. the portrait input display).
/// The resize handle and a per-orientation content minimum are reserved here so
/// growing the keyboard can never starve the content above it.
///
/// [minContent] is the floor reserved for the page content above the keyboard;
/// when null it defaults per orientation. Home passes
/// [stackedReadoutMinHeight] to keep its chord readable.
///
/// The resize handle is overlaid on the keyboard's top edge, so it is not
/// reserved here. The result may be small or negative on short screens; callers
/// feed it to [resolvePianoViewMetrics], which floors the ceiling at the base
/// height so the keyboard simply stops growing rather than overflowing.
double maxKeyboardHeightForLayout({
  required double availableHeight,
  required bool isLandscape,
  required double reservedChrome,
  double? minContent,
}) {
  final resolvedMinContent = minContent ?? (isLandscape ? 96.0 : 150.0);
  return availableHeight - reservedChrome - resolvedMinContent;
}

/// Height of the separator band drawn above the keyboard (the resize splitter
/// sits on it just above the 1px felt line, reading as one splitter line). Layout
/// space, so the keyboard's felt stays visible below it.
const double kPianoSeparatorLineHeight = 7.0;

/// Height kept for the chord, its name, and one line of other readings
/// however large the keyboard grows.
double stackedReadoutMinHeight(AppLayoutConfig config) =>
    config.chordSymbolSize + 110 * config.readoutTextScale;

/// Where the portrait chord symbol's box ends, from the top of the page. It
/// depends only on the space and the text below it, never on the chord, so the
/// symbol and name hold still.
double resolveReadoutHeroHeight({
  required double laneHeight,
  required double detailHeight,
}) => math.max(
  laneHeight * 0.35,
  math.min(laneHeight * 0.48, laneHeight - detailHeight),
);

WindowSizeClass windowSizeClassForSize(Size size) {
  final shortestSide = size.shortestSide;
  if (shortestSide >= 900) return WindowSizeClass.expanded;
  if (shortestSide >= 600) return WindowSizeClass.medium;
  return WindowSizeClass.compact;
}

WindowSizeClass windowSizeClassFor(BoxConstraints constraints) {
  return windowSizeClassForSize(constraints.biggest);
}

AppLayoutConfig resolveAppLayoutConfig(BoxConstraints constraints) {
  final isLandscape = constraints.maxWidth > constraints.maxHeight;
  final sizeClass = windowSizeClassFor(constraints);
  final base = switch ((isLandscape, sizeClass)) {
    (false, WindowSizeClass.compact) => portraitCompactLayoutConfig,
    (false, WindowSizeClass.medium) => portraitMediumLayoutConfig,
    (false, WindowSizeClass.expanded) => portraitExpandedLayoutConfig,
    (true, WindowSizeClass.compact) => landscapeCompactLayoutConfig,
    (true, WindowSizeClass.medium) => landscapeMediumLayoutConfig,
    (true, WindowSizeClass.expanded) => landscapeExpandedLayoutConfig,
  };

  final whiteKeyCount = _resolveVisibleWhiteKeyCount(
    constraints: constraints,
    isLandscape: isLandscape,
    sizeClass: sizeClass,
  );

  if (base.whiteKeyCount == whiteKeyCount) return base;

  return base.copyWith(whiteKeyCount: whiteKeyCount);
}

int _resolveVisibleWhiteKeyCount({
  required BoxConstraints constraints,
  required bool isLandscape,
  required WindowSizeClass sizeClass,
}) {
  if (isLandscape) return _fullKeyboardWhiteKeyCount;
  if (sizeClass == WindowSizeClass.compact) return _compactVisibleWhiteKeyCount;

  return PianoGeometry.visibleWhiteKeyCountForViewport(
    viewportWidth: constraints.maxWidth,
    minWhiteKeyWidth: _adaptiveMinWhiteKeyWidth,
    minVisibleWhiteKeyCount: _compactVisibleWhiteKeyCount,
    maxVisibleWhiteKeyCount: _fullKeyboardWhiteKeyCount,
  );
}

const portraitCompactLayoutConfig = AppLayoutConfig(
  sizeClass: WindowSizeClass.compact,
  isLandscape: false,
  pageInset: 20,
  chordSymbolSize: 140,
  readoutTextScale: 1.0,
  inputDisplayVisualScale: 1.0,
  tonalityBarTextScale: 1.0,
  middleCLabelTextScale: 1.0,
  whiteKeyCount: _compactVisibleWhiteKeyCount,
  whiteKeyAspectRatio: 7.0,
  firstMidiNote: 48, // C3
);

const portraitMediumLayoutConfig = AppLayoutConfig(
  sizeClass: WindowSizeClass.medium,
  isLandscape: false,
  pageInset: 28,
  chordSymbolSize: 200,
  readoutTextScale: _mediumReadoutTextScale,
  inputDisplayVisualScale: _mediumInputDisplayVisualScale,
  tonalityBarTextScale: _mediumTonalityBarTextScale,
  middleCLabelTextScale: _mediumMiddleCLabelTextScale,
  whiteKeyCount: _compactVisibleWhiteKeyCount,
  whiteKeyAspectRatio: 7.0,
  firstMidiNote: 48, // C3
);

const portraitExpandedLayoutConfig = AppLayoutConfig(
  sizeClass: WindowSizeClass.expanded,
  isLandscape: false,
  pageInset: 36,
  chordSymbolSize: 250,
  readoutTextScale: _expandedReadoutTextScale,
  inputDisplayVisualScale: _expandedInputDisplayVisualScale,
  tonalityBarTextScale: _expandedTonalityBarTextScale,
  middleCLabelTextScale: _expandedMiddleCLabelTextScale,
  whiteKeyCount: _compactVisibleWhiteKeyCount,
  whiteKeyAspectRatio: 7.0,
  firstMidiNote: 48, // C3
);

const landscapeCompactLayoutConfig = AppLayoutConfig(
  sizeClass: WindowSizeClass.compact,
  isLandscape: true,
  pageInset: 20,
  chordSymbolSize: 116,
  readoutTextScale: 1.0,
  inputDisplayVisualScale: 1.0,
  tonalityBarTextScale: 1.0,
  middleCLabelTextScale: 1.0,
  // Full 88-key view: 52 white keys from A0 (MIDI 21) to C8.
  whiteKeyCount: _fullKeyboardWhiteKeyCount,
  whiteKeyAspectRatio: 7.0,
  firstMidiNote: _keyboardLowestMidiNote,
);

const landscapeMediumLayoutConfig = AppLayoutConfig(
  sizeClass: WindowSizeClass.medium,
  isLandscape: true,
  pageInset: 28,
  chordSymbolSize: 190,
  readoutTextScale: _mediumReadoutTextScale,
  inputDisplayVisualScale: _mediumInputDisplayVisualScale,
  tonalityBarTextScale: _mediumTonalityBarTextScale,
  middleCLabelTextScale: _mediumMiddleCLabelTextScale,
  whiteKeyCount: _fullKeyboardWhiteKeyCount,
  whiteKeyAspectRatio: 7.0,
  firstMidiNote: _keyboardLowestMidiNote,
);

const landscapeExpandedLayoutConfig = AppLayoutConfig(
  sizeClass: WindowSizeClass.expanded,
  isLandscape: true,
  pageInset: 36,
  chordSymbolSize: 240,
  readoutTextScale: _expandedReadoutTextScale,
  inputDisplayVisualScale: _expandedInputDisplayVisualScale,
  tonalityBarTextScale: _expandedTonalityBarTextScale,
  middleCLabelTextScale: _expandedMiddleCLabelTextScale,
  whiteKeyCount: _fullKeyboardWhiteKeyCount,
  whiteKeyAspectRatio: 7.0,
  firstMidiNote: _keyboardLowestMidiNote,
);
