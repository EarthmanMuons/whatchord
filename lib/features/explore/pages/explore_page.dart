import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/audio/audio.dart';
import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/key/key.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/piano/piano.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../providers/explore_seed_identity_provider.dart';
import '../services/explore_copy_choices.dart';
import '../services/option_slide.dart';
import '../services/scale_selection.dart';
import '../widgets/chord_recipe.dart';
import '../widgets/explore_header.dart';
import '../widgets/explore_top_bar.dart';
import '../widgets/option_strip.dart';
import '../widgets/scale_chord_list.dart';
import '../widgets/scale_controls.dart';
import '../widgets/scale_list.dart';
import '../widgets/tone_chips.dart';

export '../widgets/explore_top_bar.dart' show ExploreTab;

const _keyBarHeight = 48.0;

/// The chord and scale that one Explore page hands to the next.
typedef _Start = ({
  ChordConstruction chord,
  bool chordIsPlaceholder,
  ScaleSelection scale,
  int? ordinal,
  bool sevenths,
});

/// Builds chords and studies scales on two tabs that share one keyboard.
class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({
    super.key,
    this.initialTab = ExploreTab.chord,
    this.seedIdentity,
  }) : _start = null;

  const ExplorePage._linked(this.initialTab, this._start) : seedIdentity = null;

  final ExploreTab initialTab;

  /// The chord to start from. Null starts from what is being played.
  final ChordIdentity? seedIdentity;

  /// Set when another Explore page opened this one.
  final _Start? _start;

  static Route<void> route({
    ExploreTab tab = ExploreTab.chord,
    ChordIdentity? seedIdentity,
  }) => MaterialPageRoute<void>(
    builder: (_) => ExplorePage(initialTab: tab, seedIdentity: seedIdentity),
  );

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  late ExploreTab _tab = widget.initialTab;
  late final SlideValue<ChordConstruction> _chord;
  late final SlideValue<ScaleSelection> _scale;

  /// Whether the chord only fills its tab, because nobody played or chose one.
  late bool _chordIsPlaceholder;
  ScalePart? _openScalePart;
  RecipePart? _openRecipePart = RecipePart.quality;
  bool _showSevenths = false;
  int? _selectedOrdinal;

  /// The chord the selected degree was last matched to.
  late ChordConstruction _matchedChord;
  late bool _hasExploreParent = widget._start != null;

  late final PreviewAnimationController _preview;
  PreviewAnimationState _previewState = PreviewAnimationState.idle;

  @override
  void initState() {
    super.initState();
    _preview = PreviewAnimationController(
      onChanged: (state) {
        if (mounted) setState(() => _previewState = state);
      },
    );

    if (widget._start case final start?) {
      _chord = SlideValue(start.chord);
      _chordIsPlaceholder = start.chordIsPlaceholder;
      _scale = SlideValue(start.scale);
      _selectedOrdinal = start.ordinal;
      _showSevenths = start.sevenths;
      _matchedChord = start.chord;
      return;
    }

    final tonality = ref.read(selectedTonalityProvider);
    _chordIsPlaceholder =
        widget.seedIdentity == null &&
        ref.read(bestChordCandidateProvider) == null &&
        ref.read(displayedBestCandidateProvider) == null;
    final ChordIdentity identity =
        widget.seedIdentity ?? ref.read(exploreSeedIdentityProvider);
    _chord = SlideValue(
      _construction(
        identity,
        rootName: spellChordRoot(identity, tonality: tonality),
      ),
    );
    _scale = SlideValue(_scaleOfShownKey());
    _selectDegreeOfChord();
  }

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  static ChordConstruction _construction(
    ChordIdentity identity, {
    required String rootName,
  }) => normalizeChordConstruction(
    ChordConstruction.fromIdentity(
      identity,
      root: Tonic.forPitchClass(identity.rootPc, preferredLabel: rootName),
    ),
  );

  /// The scale of the key named in the key bar, which can be ahead of the one
  /// chords are named in.
  ScaleSelection _scaleOfShownKey() {
    final Tonality tonality =
        ref.read(shownTonalityProvider) ?? ref.read(selectedTonalityProvider);
    return ScaleSelection.forKey(
      tonality,
      analysis: _buildExample(tonality).presentation.scaleDegreeAnalysis,
    );
  }

  ChordExample _buildExample([Tonality? tonality]) => ChordExampleBuilder.build(
    state: _chord.value,
    tonality: tonality ?? ref.read(selectedTonalityProvider),
    notation: ref.read(chordNotationStyleProvider),
    noteNameSystem: ref.read(noteNameSystemProvider),
  );

  ScaleHarmony? get _harmony => _harmonyOf(_scale.value);

  static ScaleHarmony? _harmonyOf(ScaleSelection selection) =>
      selection.kind.supportsChordHarmony
      ? ScaleHarmonizer.harmonize(selection.scale)
      : null;

  // Changes

  void _changeChord(ChordConstruction Function(ChordConstruction from) change) {
    if (!_chord.apply(change)) return;
    _chordIsPlaceholder = false;
    _preview.cancel();
    setState(() {});
  }

  void _changeScale(ScaleSelection Function(ScaleSelection from) change) {
    final before = _scale.value;
    if (!_scale.apply(change)) return;
    _preview.cancel();
    setState(() {
      // The selected degree belongs to the kind of scale, so it stays as the
      // tonic moves.
      if (!keepsSelectedOrdinalForScaleChange(
        current: before.kind,
        next: _scale.value.kind,
      )) {
        _selectedOrdinal = null;
      }
    });
  }

  void _showTab(ExploreTab tab) {
    if (tab == _tab) return;
    _preview.cancel();
    setState(() {
      _tab = tab;
      // A degree picked by hand stays until the chord changes.
      if (tab == ExploreTab.scale && _chord.value != _matchedChord) {
        _selectDegreeOfChord();
      }
    });
  }

  /// Follows a link to the other tab on a page of its own, so that going back
  /// returns here. Only one Explore page is kept behind the current one.
  void _openLinked(ExploreTab tab, _Start start) {
    _preview.cancel();
    final navigator = Navigator.of(context);
    if (_hasExploreParent) {
      navigator.removeRouteBelow(ModalRoute.of(context)!);
      _hasExploreParent = false;
    }
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ExplorePage._linked(tab, start),
        ),
      ),
    );
  }

  /// Opens the scale of the key named in the key bar.
  void _openKeyScale() {
    final scale = _scaleOfShownKey();
    final match = _degreeOfChord(_harmonyOf(scale));
    _openLinked(ExploreTab.scale, (
      chord: _chord.value,
      chordIsPlaceholder: _chordIsPlaceholder,
      scale: scale,
      ordinal: match?.ordinal,
      sevenths: match?.seventh ?? _showSevenths,
    ));
  }

  ({int ordinal, bool seventh})? _degreeOfChord(ScaleHarmony? harmony) =>
      _chordIsPlaceholder
      ? null
      : matchingScaleDegree(
          harmony: harmony,
          rootPc: _chord.value.rootPc,
          quality: _chord.value.quality,
        );

  /// Marks the scale degree that the chord on the other tab sits on, if any.
  void _selectDegreeOfChord() {
    _matchedChord = _chord.value;
    if (_chordIsPlaceholder) return;
    final match = _degreeOfChord(_harmony);
    _selectedOrdinal = match?.ordinal;
    if (match != null) _showSevenths = match.seventh;
  }

  void _openDegree(ScaleDegreeHarmony degree) {
    final quality = _showSevenths ? degree.seventhQuality : degree.triadQuality;
    _openLinked(ExploreTab.chord, (
      chord: _construction(
        ChordIdentity(
          rootPc: degree.rootPc,
          bassPc: degree.rootPc,
          quality: quality,
          presentIntervalsMask: quality.canonicalMask,
        ),
        rootName: degree.rootName,
      ),
      chordIsPlaceholder: false,
      scale: _scale.value,
      ordinal: degree.ordinal,
      sevenths: _showSevenths,
    ));
  }

  /// Highlights a degree's chord, or clears it when it is already highlighted.
  void _toggleDegree(ScaleDegreeHarmony degree) {
    _preview.cancel();
    setState(
      () => _selectedOrdinal = degree.ordinal == _selectedOrdinal
          ? null
          : degree.ordinal,
    );
  }

  // Playback

  void _playChord(List<int> notes) {
    _preview.startChord(notes);
    ref.read(audioMonitorNotifier.notifier).playRolledPreviewNotes(notes);
  }

  void _playScale() {
    final notes = scaleRunMidi(_scale.value.scale);
    _preview.startRun(notes);
    ref.read(audioMonitorNotifier.notifier).playSequencePreviewNotes(notes);
  }

  // Layout

  @override
  Widget build(BuildContext context) {
    // Watched here so that the getters above can read them.
    ref
      ..watch(selectedTonalityProvider)
      ..watch(chordNotationStyleProvider)
      ..watch(noteNameSystemProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final config = resolveAppLayoutConfig(constraints);
        final isLandscape = config.isLandscape;
        final viewPadding = MediaQuery.viewPaddingOf(context);
        final horizontalInset =
            config.pageInset +
            (isLandscape ? math.max(viewPadding.left, viewPadding.right) : 0);

        return Scaffold(
          body: Column(
            children: [
              ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: SafeArea(
                  bottom: false,
                  left: !isLandscape,
                  right: !isLandscape,
                  child: ExploreTopBar(
                    toolbarHeight: config.tightenForStatusBar
                        ? kAndroidLandscapeToolbarHeight
                        : kToolbarHeight,
                    contentBottomInset: config.tightenForStatusBar
                        ? kAndroidLandscapeToolbarBottomInset
                        : 0,
                    horizontalInset: horizontalInset,
                    tab: _tab,
                    onTabChanged: _showTab,
                  ),
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  left: !isLandscape,
                  right: !isLandscape,
                  child: LayoutBuilder(
                    builder: (context, body) => switch (_tab) {
                      ExploreTab.chord => _buildChordTab(
                        config,
                        horizontalInset,
                        body.maxHeight,
                      ),
                      ExploreTab.scale => _buildScaleTab(
                        config,
                        horizontalInset,
                        body.maxHeight,
                      ),
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  double _maxKeyboardHeight(
    AppLayoutConfig config,
    double available,
    double reservedChrome,
  ) => maxKeyboardHeightForLayout(
    availableHeight: available,
    isLandscape: config.isLandscape,
    reservedChrome: reservedChrome,
    minContent: config.isLandscape
        ? null
        : ExploreHeader.stackedHeight(context, config) + 80,
  );

  Set<int> _keyboardNotes(Set<int> atRest) {
    if (_previewState.isRunning) return _previewState.activeNotes;
    final live = ref.watch(liveSoundingNoteNumbersProvider);
    return live.isNotEmpty ? live : atRest;
  }

  Set<int> get _playingPitchClasses => {
    if (_previewState.isRunning)
      for (final note in _previewState.activeNotes) note % 12,
  };

  Widget _buildChordTab(
    AppLayoutConfig config,
    double horizontalInset,
    double available,
  ) {
    final example = _buildExample();
    final presentation = example.presentation;
    final noteNameSystem = ref.read(noteNameSystemProvider);
    final playing = _playingPitchClasses;

    ExploreHeader header(ExploreHeaderLayout layout) => ExploreHeader(
      config: config,
      layout: layout,
      symbol: chordSymbolDisplayParts(
        presentation.symbol,
        noteNameSystem: noteNameSystem,
      ),
      semanticLabel: presentation.semanticLabel,
      name: presentation.longLabel,
      chipsLabel: 'Chord members',
      chips: [
        for (final (index, member) in example.members.indexed)
          _toneChip(
            pitchClass: example.memberPitchClassesInOrder[index],
            note: member,
            degree: toGlyphAccidentals(example.memberDegrees[index]),
            noteNameSystem: noteNameSystem,
            playing: playing.contains(example.memberPitchClassesInOrder[index]),
          ),
      ],
      copyChoices: chordCopyChoices(example, noteNameSystem: noteNameSystem),
      playLabel: 'Play chord',
      onPlay: () => _playChord(example.normalizedVoicing),
    );

    ChordRecipe recipe({bool revealAtStart = true}) => ChordRecipe(
      revealAtStart: revealAtStart,
      state: _chord.value,
      example: example,
      noteNameSystem: noteNameSystem,
      expanded: config.isRoomy,
      open: _openRecipePart,
      onOpen: (part) => setState(() => _openRecipePart = part),
      onChanged: _changeChord,
      slide: SlideCallbacks(onStart: _chord.beginSlide, onEnd: _chord.endSlide),
    );

    return Column(
      children: [
        Expanded(
          child: config.isLandscape
              ? _SideBySide(
                  horizontalInset: horizontalInset,
                  config: config,
                  left: _CenteredScroll(
                    child: header(
                      config.isRoomy
                          ? ExploreHeaderLayout.column
                          : ExploreHeaderLayout.stacked,
                    ),
                  ),
                  right: FadedScrollView(
                    key: const PageStorageKey('recipe'),
                    padding: EdgeInsets.only(top: config.isRoomy ? 20 : 4),
                    child: recipe(),
                  ),
                )
              : _Stacked(
                  horizontalInset: horizontalInset,
                  header: header(ExploreHeaderLayout.stacked),
                  gap: config.isRoomy ? 24 : 8,
                  body: (header) => FadedScrollView(
                    key: const PageStorageKey('recipe'),
                    child: header == null
                        ? recipe()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [header, recipe(revealAtStart: false)],
                          ),
                  ),
                ),
        ),
        ResizableKeyboardArea(
          config: config,
          maxKeyboardHeight: _maxKeyboardHeight(
            config,
            available,
            _keyBarHeight + kPianoSeparatorLineHeight + 1,
          ),
          highlightedNotes: _keyboardNotes(example.normalizedVoicing.toSet()),
          normalHighlightPitchClasses: example.memberPitchClasses,
          hasTonalityBar: true,
          topBar: TonalityBar(
            height: _keyBarHeight,
            scaleDegreeAnalysis: presentation.scaleDegreeAnalysis,
            useDetectedScaleDegrees: false,
            onScaleDegreesTap: _openKeyScale,
            horizontalInset: horizontalInset,
            textScaleMultiplier: config.tonalityBarTextScale,
            showAllDegrees: config.isRoomy,
          ),
        ),
      ],
    );
  }

  Widget _buildScaleTab(
    AppLayoutConfig config,
    double horizontalInset,
    double available,
  ) {
    final selection = _scale.value;
    final scale = selection.scale;
    final tones = ScaleToneBuilder.build(scale);
    final harmony = _harmony;
    final noteNameSystem = ref.read(noteNameSystemProvider);
    final notation = ref.read(chordNotationStyleProvider);
    final chordTonality = Tonality(scale.tonic, TonalityMode.major);
    final tonicLabel = noteDisplayLabel(
      scale.tonic.label,
      noteNameSystem: noteNameSystem,
    );
    final scaleName = selection.entry.headerLabel;
    final function = selectedScaleDegreeFunctionLabel(
      scale: scale,
      selectedOrdinal: _selectedOrdinal,
      supportsChordHarmony: harmony != null,
    );
    final selectedChord = selectedDegreeChordMidi(
      scale: scale,
      harmony: harmony,
      selectedOrdinal: _selectedOrdinal,
      showSevenths: _showSevenths,
    );
    final selectedPitchClasses = {for (final note in selectedChord) note % 12};
    final playing = _playingPitchClasses;

    ExploreHeader header(ExploreHeaderLayout layout) => ExploreHeader(
      config: config,
      layout: layout,
      symbol: ChordSymbolDisplayParts(
        root: tonicLabel,
        quality: ' $scaleName',
        bass: null,
      ),
      semanticLabel:
          '${noteSemanticLabel(scale.tonic.label, noteNameSystem: noteNameSystem)}'
          ' $scaleName scale',
      name:
          function ??
          (harmony == null
              ? '${tones.tones.length}-note scale'
              : 'Tap a chord to see its notes in the scale'),
      chipsLabel: 'Scale tones',
      chips: [
        for (final tone in tones.tones)
          _toneChip(
            pitchClass: tone.pitchClass,
            note: tone.name,
            degree: tone.degreeLabel,
            noteNameSystem: noteNameSystem,
            playing: playing.contains(tone.pitchClass),
            outlined: selectedPitchClasses.contains(tone.pitchClass),
          ),
      ],
      copyChoices: scaleCopyChoices(
        name: '$tonicLabel $scaleName scale',
        tones: tones,
        harmony: harmony,
        showSevenths: _showSevenths,
        notation: notation,
        noteNameSystem: noteNameSystem,
      ),
      // The name always plays its scale. Play plays what the keyboard shows.
      onSymbolTap: selectedChord.isEmpty ? null : _playScale,
      playLabel: selectedChord.isEmpty ? 'Play scale' : 'Play chord',
      onPlay: selectedChord.isEmpty
          ? _playScale
          : () => _playChord(selectedChord.toList()),
    );

    final slide = SlideCallbacks(
      onStart: _scale.beginSlide,
      onEnd: _scale.endSlide,
    );
    final tonicPicker = ScaleTonicPicker(
      selection: selection,
      noteNameSystem: noteNameSystem,
      onChanged: _changeScale,
      slide: slide,
    );
    final scaleList = ScaleList(
      selected: selection.entry,
      onChanged: (entry) => _changeScale((from) => from.withEntry(entry)),
    );
    final sevenths = SeventhsButton(
      selected: _showSevenths,
      onChanged: harmony == null
          ? null
          : (value) {
              _preview.cancel();
              setState(() => _showSevenths = value);
            },
    );
    final chords = ScaleChordList(
      harmony: harmony,
      tonality: chordTonality,
      notation: notation,
      noteNameSystem: noteNameSystem,
      showSevenths: _showSevenths,
      selectedOrdinal: _selectedOrdinal,
      onSelect: _toggleDegree,
      onOpen: _openDegree,
    );

    Widget content({required bool columns}) {
      if (columns) {
        return _Stacked(
          horizontalInset: horizontalInset,
          header: header(
            config.isLandscape
                ? ExploreHeaderLayout.wide
                : ExploreHeaderLayout.stacked,
          ),
          gap: 16,
          scrollsHeader: false,
          body: (_) => Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SectionLabel('Tonic'),
                    tonicPicker,
                    const SizedBox(height: 12),
                    Expanded(
                      child: FadedScrollView(
                        key: const PageStorageKey('scales'),
                        child: scaleList,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 40),
              Expanded(
                child: FadedScrollView(
                  key: const PageStorageKey('degrees'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(child: _SectionLabel('Chords')),
                          sevenths,
                        ],
                      ),
                      chords,
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      } else {
        final selectors = Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: ScaleSelectorRow(
            tonicLabel: tonicLabel,
            scaleLabel: selection.entry.label,
            open: _openScalePart,
            onToggle: (part) => setState(
              () => _openScalePart = _openScalePart == part ? null : part,
            ),
            sevenths: sevenths,
          ),
        );
        // The selectors stay in place unless [above] scrolls with them.
        Widget controls({required bool scrollAll, Widget? above}) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!scrollAll) selectors,
            Expanded(
              child: FadedScrollView(
                key: PageStorageKey(
                  _openScalePart == ScalePart.scale ? 'scales' : 'degrees',
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ?above,
                    if (scrollAll) selectors,
                    if (_openScalePart == ScalePart.tonic) ...[
                      tonicPicker,
                      const SizedBox(height: 8),
                    ],
                    if (_openScalePart == ScalePart.scale)
                      scaleList
                    else
                      chords,
                  ],
                ),
              ),
            ),
          ],
        );
        return config.isLandscape
            ? _SideBySide(
                horizontalInset: horizontalInset,
                config: config,
                left: _CenteredScroll(
                  child: header(ExploreHeaderLayout.stacked),
                ),
                right: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: controls(scrollAll: LargeText.of(context)),
                ),
              )
            : _Stacked(
                horizontalInset: horizontalInset,
                header: header(ExploreHeaderLayout.stacked),
                gap: 8,
                body: (header) =>
                    controls(scrollAll: header != null, above: header),
              );
      }
    }

    // Two columns need height as well as width, and more of it for large text.
    final textScale = LargeText.scalerOf(context).scale(1);
    final columnsHeight = config.isLandscape
        ? 160 + 180 * textScale
        : 200 + 240 * textScale;
    // Landscape sets the name and the notes on one line.
    final columnsWidth = config.isLandscape ? 400 + 400 * textScale : 0;

    final scalePitchClasses = scale.pitchClasses.toSet();
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => content(
              columns:
                  config.isRoomy &&
                  constraints.maxHeight >= columnsHeight &&
                  constraints.maxWidth >= columnsWidth,
            ),
          ),
        ),
        ResizableKeyboardArea(
          config: config,
          maxKeyboardHeight: _maxKeyboardHeight(
            config,
            available,
            kPianoSeparatorLineHeight + 1,
          ),
          highlightedNotes: _keyboardNotes(selectedChord),
          scaleNotes: {
            for (
              var midi = PianoGeometry.fullKeyboardLowestMidi;
              midi <= PianoGeometry.fullKeyboardHighestMidi;
              midi++
            )
              if (scalePitchClasses.contains(midi % 12)) midi,
          },
          tonicPitchClass: scale.tonic.pitchClass,
        ),
      ],
    );
  }

  static ToneChip _toneChip({
    required int pitchClass,
    required String note,
    required String degree,
    required NoteNameSystem noteNameSystem,
    required bool playing,
    bool outlined = false,
  }) => ToneChip(
    pitchClass: pitchClass,
    note: noteDisplayLabel(note, noteNameSystem: noteNameSystem),
    degree: degree,
    semanticLabel:
        '${noteSemanticLabel(note, noteNameSystem: noteNameSystem)}, '
        'degree ${spokenDegreeLabel(degree)}',
    playing: playing,
    outlined: outlined,
  );
}

class _Stacked extends StatelessWidget {
  const _Stacked({
    required this.horizontalInset,
    required this.header,
    required this.gap,
    required this.body,
    this.scrollsHeader = true,
  });

  final double horizontalInset;
  final Widget header;
  final double gap;

  /// Receives the header when it should scroll with the body.
  final Widget Function(Widget? header) body;
  final bool scrollsHeader;

  /// With large text, the header scrolls away below this height.
  static const _roomForFixedHeader = 520;

  @override
  Widget build(BuildContext context) {
    final large = scrollsHeader && LargeText.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalInset, 8, horizontalInset, 0),
      child: LayoutBuilder(
        builder: (context, constraints) =>
            large && constraints.maxHeight < _roomForFixedHeader
            ? body(
                Padding(
                  padding: EdgeInsets.only(bottom: gap),
                  child: header,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  SizedBox(height: gap),
                  Expanded(child: body(null)),
                ],
              ),
      ),
    );
  }
}

class _SideBySide extends StatelessWidget {
  const _SideBySide({
    required this.horizontalInset,
    required this.config,
    required this.left,
    required this.right,
  });

  final double horizontalInset;
  final AppLayoutConfig config;
  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: horizontalInset),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: config.isRoomy ? 2 : 1, child: left),
        SizedBox(width: config.isRoomy ? 40 : 28),
        Expanded(flex: config.isRoomy ? 3 : 1, child: right),
      ],
    ),
  );
}

/// Centers [child] vertically and scrolls it when it does not fit.
class _CenteredScroll extends StatelessWidget {
  const _CenteredScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Center(child: SingleChildScrollView(primary: false, child: child));
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: Text(
        text,
        maxLines: 1,
        textScaler: LargeText.scalerOf(context),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontSize: 16,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}
