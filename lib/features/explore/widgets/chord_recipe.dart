import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import 'note_picker.dart';
import 'option_strip.dart';

enum RecipePart { root, quality, fifth, seventh, extensions, bass }

/// The choices that make up a chord.
///
/// Phones list each part with its current choice and open one at a time.
/// Tablets show every option at once ([expanded]).
class ChordRecipe extends StatefulWidget {
  const ChordRecipe({
    super.key,
    required this.state,
    required this.example,
    required this.noteNameSystem,
    required this.expanded,
    this.revealAtStart = true,
    required this.open,
    required this.onOpen,
    required this.onChanged,
    required this.slide,
  });

  final ChordConstruction state;
  final ChordExample example;
  final NoteNameSystem noteNameSystem;
  final bool expanded;

  /// Whether to scroll to the open part when the page opens.
  final bool revealAtStart;

  /// The part that shows its options on phones. The page keeps it, so leaving
  /// the tab does not lose the place.
  final RecipePart? open;
  final ValueChanged<RecipePart?> onOpen;

  /// Receives a function from the chord a slide began on to the new chord.
  final ValueChanged<ChordConstruction Function(ChordConstruction from)>
  onChanged;
  final SlideCallbacks slide;

  @override
  State<ChordRecipe> createState() => _ChordRecipeState();
}

class _ChordRecipeState extends State<ChordRecipe> {
  static const _revealed = 'revealedPart';

  final _listKey = GlobalKey();
  final _openKey = GlobalKey();
  RecipePart? get _open => widget.open;

  /// Keeps the list from shortening mid-slide, which could scroll the options
  /// out from under the finger.
  double _heldHeight = 0;

  SlideCallbacks get _slide => SlideCallbacks(
    onStart: () {
      final height = _listKey.currentContext?.size?.height;
      if (height != null) setState(() => _heldHeight = height);
      widget.slide.onStart();
    },
    onEnd: widget.slide.onEnd,
  );

  void _toggle(RecipePart part) {
    final opens = part != _open;
    setState(() => _heldHeight = 0);
    widget.onOpen(opens ? part : null);
    if (opens) _revealOpenPart();
  }

  @override
  void initState() {
    super.initState();
    if (!widget.expanded && widget.revealAtStart) {
      _revealOpenPart(onlyIfNew: true);
    }
  }

  /// With [onlyIfNew], coming back to a part keeps the place on the page.
  void _revealOpenPart({bool onlyIfNew = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final opened = _openKey.currentContext;
      if (!mounted || opened == null) return;
      final storage = PageStorage.of(context);
      final last = storage.readState(context, identifier: _revealed);
      storage.writeState(context, _open, identifier: _revealed);
      if (onlyIfNew && last == _open) return;
      unawaited(
        Scrollable.ensureVisible(
          opened,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: Motion.of(context)
              .travel(const Duration(milliseconds: 180)),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final parts = _parts();
    if (widget.expanded) {
      return Column(
        children: [
          for (final part in parts)
            for (final (index, group) in part.groups.indexed)
              _ExpandedLine(
                label: index == 0 ? part.label : group.title,
                child: group.child,
              ),
        ],
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: _heldHeight),
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: Column(
          key: _listKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final part in parts)
              _RecipeRow(
                key: part.id == _open ? _openKey : ValueKey(part.id),
                part: part,
                open: part.id == _open,
                onToggle: () => _toggle(part.id),
              ),
          ],
        ),
      ),
    );
  }

  List<_Part> _parts() {
    final state = widget.state;
    final sevenths = availableSeventhKindsFor(state.baseQuality);
    final fifths = availableFifthAlterationsFor(
      baseQuality: state.baseQuality,
      seventhKind: state.seventhKind,
    );
    // Stays for sevenths that allow only one fifth, so that sliding between them
    // does not move their own row.
    final offersFifths = sevenths.any(
      (kind) =>
          availableFifthAlterationsFor(
            baseQuality: state.baseQuality,
            seventhKind: kind,
          ).length >
          1,
    );
    final extensionGroups = buildExtensionOptionGroups(state.quality);
    final rootNote = noteDisplayLabel(
      state.root.label,
      noteNameSystem: widget.noteNameSystem,
    );

    final bassOptions = _bassOptions();
    final bass = bassOptions.where((option) => option.selected).firstOrNull;

    return [
      _Part(RecipePart.root, 'Root', rootNote, [
        _Group(
          NotePicker(
            value: state.root,
            choices: Tonic.values,
            noteNameSystem: widget.noteNameSystem,
            slide: _slide,
            onChanged: (pick) => widget.onChanged(
              (from) => constructionWithRoot(from, pick(from.root)),
            ),
          ),
        ),
      ]),
      _Part(RecipePart.quality, 'Quality', _qualityLabel(state.baseQuality), [
        _slidable([
          for (final quality in BaseQuality.values)
            _choice(
              _qualityLabel(quality),
              _qualitySpoken(quality),
              quality == state.baseQuality,
              (from) => constructionWithBaseQuality(from, quality),
            ),
        ]),
      ]),
      if (offersFifths)
        _Part(RecipePart.fifth, 'Fifth', _fifthLabel(state.fifthAlteration), [
          _slidable([
            for (final fifth in fifths)
              _choice(
                _fifthLabel(fifth),
                _fifthSpoken(fifth),
                fifth == state.fifthAlteration,
                (from) => constructionWithFifthAlteration(from, fifth),
              ),
          ]),
        ]),
      if (sevenths.length > 1)
        _Part(
          RecipePart.seventh,
          'Sixth or seventh',
          _seventhLabel(state.seventhKind),
          [
            _slidable([
              for (final kind in sevenths)
                _choice(
                  _seventhLabel(kind),
                  _seventhSpoken(kind),
                  kind == state.seventhKind,
                  (from) => constructionWithSeventhKind(from, kind),
                ),
            ]),
          ],
        ),
      if (extensionGroups.isNotEmpty)
        _Part(
          RecipePart.extensions,
          'Extensions',
          _extensionsLabel(extensionGroups),
          [for (final group in extensionGroups) _extensionGroup(group)],
        ),
      _Part(RecipePart.bass, 'Bass note', bass?.label ?? 'Root', [
        _slidable(bassOptions),
      ]),
    ];
  }

  StripOption _choice(
    String label,
    String spoken,
    bool selected,
    ChordConstruction Function(ChordConstruction from) change, {
    String? detail,
  }) => StripOption(
    label: label,
    detail: detail,
    semanticLabel: spoken,
    selected: selected,
    onSelected: () => widget.onChanged(change),
  );

  _Group _slidable(List<StripOption> options, {String title = ''}) => _Group(
    OptionStrip(
      options: options,
      // A lone option keeps to one button's width.
      slide: options.length > 1 ? _slide : null,
      minOptionWidth: widget.expanded ? 58 : 64,
    ),
    title: title,
  );

  _Group _extensionGroup(ExtensionOptionGroup group) {
    final options = [
      for (final choice in group.choices)
        _choice(
          choice.label,
          choice.semanticLabel,
          _isSelected(group, choice),
          (from) => constructionWithExtensions(
            from,
            selectExtensionChoice(
              quality: from.quality,
              currentExtensions: from.extensions,
              group: group,
              choice: choice,
            ),
          ),
        ),
    ];
    // Sliding would switch on everything along the way.
    return group.allowsMultiple
        ? _Group(
            OptionStrip(
              options: options,
              minOptionWidth: widget.expanded ? 58 : 64,
            ),
            title: group.label,
          )
        : _slidable(options, title: group.label);
  }

  bool _isSelected(ExtensionOptionGroup group, ExtensionChoice choice) {
    final chosen = widget.state.extensions;
    final extension = choice.extension;
    return extension != null
        ? chosen.contains(extension)
        : !group.choices.any((other) => chosen.contains(other.extension));
  }

  String _extensionsLabel(List<ExtensionOptionGroup> groups) {
    final labels = [
      for (final group in groups)
        for (final choice in group.choices)
          if (choice.extension != null && _isSelected(group, choice))
            choice.label,
    ];
    return labels.isEmpty ? 'None' : labels.join(', ');
  }

  List<StripOption> _bassOptions() {
    final example = widget.example;
    return [
      for (final (index, name) in example.members.indexed)
        if (example.memberPitchClassesInOrder[index] case final pc)
          _choice(
            pc == widget.state.rootPc
                ? 'Root'
                : '/${noteDisplayLabel(name, noteNameSystem: widget.noteNameSystem)}',
            pc == widget.state.rootPc
                ? 'Root position'
                : 'Bass ${noteSemanticLabel(name, noteNameSystem: widget.noteNameSystem)}',
            pc == widget.state.bassPc,
            (from) => constructionWithBass(from, pc),
            detail: toGlyphAccidentals(example.memberDegrees[index]),
          ),
    ];
  }
}

class _Part {
  const _Part(this.id, this.label, this.value, this.groups);

  final RecipePart id;
  final String label;
  final String value;
  final List<_Group> groups;
}

class _Group {
  const _Group(this.child, {this.title = ''});

  final Widget child;
  final String title;
}

class _RecipeRow extends StatelessWidget {
  const _RecipeRow({
    super.key,
    required this.part,
    required this.open,
    required this.onToggle,
  });

  final _Part part;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: 16);
    final scaler = LargeText.scalerOf(context);
    // Large text puts the value under its label.
    final large = LargeText.of(context);
    final label = Text(
      part.label,
      textScaler: scaler,
      style: style.copyWith(color: cs.onSurfaceVariant),
    );
    final value = Text(
      part.value,
      textAlign: large ? TextAlign.start : TextAlign.end,
      maxLines: large ? null : 1,
      overflow: large ? null : TextOverflow.ellipsis,
      textScaler: scaler,
      style: style.copyWith(color: cs.onSurface, fontWeight: FontWeight.w600),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            button: true,
            expanded: open,
            label: part.label,
            value: part.value,
            onTap: onToggle,
            excludeSemantics: true,
            child: InkWell(
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    if (large)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [label, value],
                          ),
                        ),
                      )
                    else ...[
                      label,
                      const SizedBox(width: 12),
                      Expanded(child: value),
                    ],
                    const SizedBox(width: 6),
                    Icon(
                      open ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: cs.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open) ...[
            for (final group in part.groups) ...[
              if (part.groups.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    group.title,
                    textScaler: scaler,
                    style: style.copyWith(
                      fontSize: 14,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              group.child,
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

class _ExpandedLine extends StatelessWidget {
  const _ExpandedLine({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final large = LargeText.of(context);
    final title = ExcludeSemantics(
      child: Text(
        label,
        maxLines: 2,
        textScaler: LargeText.scalerOf(context),
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(fontSize: 16, height: 1.15, color: cs.onSurfaceVariant),
      ),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [title, const SizedBox(height: 4), child],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 128,
                    height: 48,
                    child: Align(alignment: Alignment.centerLeft, child: title),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: child),
                ],
              ),
      ),
    );
  }
}

String _qualityLabel(BaseQuality quality) => switch (quality) {
  BaseQuality.major => 'Major',
  BaseQuality.minor => 'Minor',
  BaseQuality.power => 'Power',
  BaseQuality.diminished => 'Dim',
  BaseQuality.augmented => 'Aug',
  BaseQuality.sus2 => 'Sus2',
  BaseQuality.sus4 => 'Sus4',
  BaseQuality.sus2sus4 => 'Sus2/4',
};

String _qualitySpoken(BaseQuality quality) => switch (quality) {
  BaseQuality.major => 'Major',
  BaseQuality.minor => 'Minor',
  BaseQuality.power => 'Power chord',
  BaseQuality.diminished => 'Diminished',
  BaseQuality.augmented => 'Augmented',
  BaseQuality.sus2 => 'Suspended second',
  BaseQuality.sus4 => 'Suspended fourth',
  BaseQuality.sus2sus4 => 'Suspended second and fourth',
};

String _seventhLabel(SeventhKind kind) => switch (kind) {
  SeventhKind.none => 'None',
  SeventhKind.sixth => '6',
  SeventhKind.dominant7 => '7',
  SeventhKind.major7 => 'maj7',
  SeventhKind.minor7 => 'm7',
  SeventhKind.minorMajor7 => 'm(maj7)',
  SeventhKind.halfDiminished7 => 'ø7',
  SeventhKind.diminished7 => '°7',
};

String _seventhSpoken(SeventhKind kind) => switch (kind) {
  SeventhKind.none => 'No sixth or seventh',
  SeventhKind.sixth => 'Sixth',
  SeventhKind.dominant7 => 'Dominant seventh',
  SeventhKind.major7 => 'Major seventh',
  SeventhKind.minor7 => 'Minor seventh',
  SeventhKind.minorMajor7 => 'Minor-major seventh',
  SeventhKind.halfDiminished7 => 'Half-diminished seventh',
  SeventhKind.diminished7 => 'Diminished seventh',
};

String _fifthLabel(FifthAlteration fifth) => switch (fifth) {
  FifthAlteration.natural => '5',
  FifthAlteration.flat => '♭5',
  FifthAlteration.sharp => '♯5',
};

String _fifthSpoken(FifthAlteration fifth) => switch (fifth) {
  FifthAlteration.natural => 'Natural fifth',
  FifthAlteration.flat => 'Flat fifth',
  FifthAlteration.sharp => 'Sharp fifth',
};
