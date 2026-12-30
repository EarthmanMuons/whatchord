import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/features/explore/explore.dart';
import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import 'analysis_details_sheet.dart';
import 'full_screen_flight.dart';
import 'other_readings.dart';

/// The chord being played with its full name.
///
/// The other readings follow the name, except on landscape phones.
class ChordReadout extends ConsumerWidget {
  const ChordReadout({super.key, required this.config});

  final AppLayoutConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(heldIdentityDisplayProvider);
    final showIdle = ref.watch(playPromptVisibleProvider);

    return AnimatedSwitcher(
      // The prompt eases in, while chords appear at once.
      duration: Duration(milliseconds: identity == null ? 400 : 0),
      reverseDuration: const Duration(milliseconds: 90),
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: identity != null
          ? _Identity(
              key: const ValueKey('identity'),
              config: config,
              identity: identity,
            )
          : showIdle
          ? _Idle(key: const ValueKey('idle'), config: config)
          // Between chords the page stays quiet rather than flashing the logo.
          : Semantics(
              key: const ValueKey('waiting'),
              container: true,
              label: 'No input',
            ),
    );
  }
}

class _Identity extends ConsumerWidget {
  const _Identity({super.key, required this.config, required this.identity});

  final AppLayoutConfig config;
  final IdentityDisplay identity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spoken = ref.watch(spokenIdentityProvider);
    final exploreSeed = ref.watch(exploreSeedIdentityProvider);

    void openExplore() => unawaited(
      Navigator.of(context).push(ExplorePage.route(seedIdentity: exploreSeed)),
    );
    void openDetails() =>
        unawaited(showAnalysisDetailsSheet(context, identity: identity));

    return _ReadoutFrame(
      config: config,
      // The symbol and name read as one thing, in plain English.
      wrap: (child) => Semantics(
        container: true,
        excludeSemantics: true,
        button: true,
        // Read out while playing, once the chord has settled.
        liveRegion: spoken != null,
        label: (spoken ?? identity).semanticLabel,
        value: spoken?.secondaryLabel?.replaceAll(' · ', ', '),
        onTap: openExplore,
        onTapHint: 'Open Explore',
        onLongPress: openDetails,
        onLongPressHint: 'Show analysis details',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: openExplore,
          onLongPress: openDetails,
          child: child,
        ),
      ),
      hero: FullScreenFlightText(
        id: FullScreenText.symbol,
        child: IdentitySymbol(identity, size: config.chordSymbolSize),
      ),
      name: FullScreenFlightText(
        id: FullScreenText.name,
        child: IdentityName(identity, config: config),
      ),
      showOtherReadings: config.isStacked,
    );
  }
}

/// What is being played, in large letters.
class IdentitySymbol extends ConsumerWidget {
  const IdentitySymbol(this.identity, {super.key, required this.size});

  final IdentityDisplay identity;

  /// The root's font size when there is room for it.
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (identity) {
    ChordDisplay(:final symbol) => ChordSymbolText(
      parts: chordSymbolDisplayParts(
        symbol,
        noteNameSystem: ref.watch(noteNameSystemProvider),
      ),
      maxSize: size,
    ),
    NoteDisplay(:final noteName) => ChordSymbolText(
      parts: ChordSymbolDisplayParts(root: noteName, quality: '', bass: null),
      maxSize: size,
    ),
    IntervalDisplay(:final lowerName, :final upperName) =>
      ChordSymbolText.interval(lowerName, upperName, maxSize: size),
  };
}

/// The name in words, with the bass and inversion on a quieter line below. When
/// space runs short the inversion goes first, then the line break, and then the
/// text shrinks.
class IdentityName extends StatelessWidget {
  const IdentityName(
    this.identity, {
    super.key,
    required this.config,
    this.scale = 1,
    this.maxLines,
  });

  final IdentityDisplay identity;
  final AppLayoutConfig config;
  final double scale;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final detail = identity.secondaryLabel;
    final name = switch (identity) {
      ChordDisplay(:final chordName) => chordName,
      IntervalDisplay(:final longLabel) => longLabel,
      NoteDisplay(:final longLabel) => detail ?? longLabel,
    };
    final (bass, qualifier) = switch (identity) {
      ChordDisplay(:final bassName) => (bassName, detail),
      _ => (null, null),
    };

    final base = _nameStyle(context, config);
    final style = base.copyWith(fontSize: base.fontSize! * scale);
    final scaler = readoutTextScaler(context);
    final direction = Directionality.of(context);
    final maxLines = this.maxLines ?? (config.isLandscape ? 2 : 3);

    TextSpan span(String separator, Iterable<String> rest) => TextSpan(
      text: name,
      children: [
        if (rest.isNotEmpty)
          TextSpan(
            text: '$separator${rest.join(' · ')}',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
    final options = [
      span('\n', [?bass, ?qualifier]),
      span('\n', [?bass]),
      span(' ', [?bass]),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        bool fits(TextSpan option, [double? fontSize]) {
          final painter = TextPainter(
            text: TextSpan(
              style: style.copyWith(fontSize: fontSize),
              children: [option],
            ),
            textDirection: direction,
            textScaler: scaler,
            maxLines: maxLines,
          )..layout(maxWidth: constraints.maxWidth);
          final fits = !painter.didExceedMaxLines;
          painter.dispose();
          return fits;
        }

        final option = options.firstWhere(fits, orElse: () => options.last);
        var fontSize = style.fontSize!;
        while (fontSize > 9 && !fits(option, fontSize)) {
          fontSize -= 0.5;
        }

        return Text.rich(
          option,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          textScaler: scaler,
          style: style.copyWith(fontSize: fontSize),
        );
      },
    );
  }
}

/// Before anything is played: the app's name and what to do first.
class _Idle extends ConsumerWidget {
  const _Idle({super.key, required this.config});

  final AppLayoutConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final guiding = ref.watch(firstChordGuideActiveProvider);
    final entering = ref.watch(lookupActiveProvider);
    // Trying to connect counts, so the hint does not flash by at launch.
    final canPlay = ref.watch(
      midiConnectionStatusProvider.select(
        (status) => switch (status.phase) {
          MidiConnectionPhase.connected ||
          MidiConnectionPhase.connecting ||
          MidiConnectionPhase.retrying => true,
          _ => false,
        },
      ),
    );
    final (title, hint) = guiding
        ? ('Build your first chord', null)
        : entering
        ? ('Tap some notes', 'Start with the lowest one.')
        : (
            'Play a chord',
            canPlay
                ? 'Or enter the notes by hand.'
                : 'Connect a keyboard or enter notes.',
          );
    final base = _nameStyle(context, config);
    final scaler = readoutTextScaler(context);
    final logoSize = (config.isStacked ? 64 : 52) * config.readoutTextScale;

    final logo = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            'assets/logos/whatchord_logo_circle.svg',
            width: logoSize,
            height: logoSize,
            colorFilter: ColorFilter.mode(cs.primary, BlendMode.srcIn),
            excludeFromSemantics: true,
          ),
          const SizedBox(width: 12),
          Text.rich(
            const TextSpan(
              text: 'What',
              children: [
                TextSpan(
                  text: 'Chord',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            semanticsLabel: 'What Chord',
            textScaler: TextScaler.noScaling,
            style: base.copyWith(
              fontSize: logoSize * 0.62,
              fontWeight: FontWeight.w400,
              letterSpacing: logoSize * -0.03,
            ),
          ),
        ],
      ),
    );
    final prompt = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, textScaler: scaler, style: base),
        if (hint != null) ...[
          const SizedBox(height: 4),
          Text(
            hint,
            textScaler: scaler,
            style: base.copyWith(
              fontSize: base.fontSize! * 0.85,
              fontWeight: FontWeight.w400,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );

    // Beside the buttons there is no chord to line up with, so it centers.
    if (!config.isStacked) {
      return Center(
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: Alignment.centerLeft, child: logo),
              const SizedBox(height: 14),
              prompt,
            ],
          ),
        ),
      );
    }

    return _ReadoutFrame(
      config: config,
      wrap: (child) => child,
      hero: Align(
        alignment: Alignment.bottomLeft,
        child: Padding(padding: const EdgeInsets.only(bottom: 14), child: logo),
      ),
      name: prompt,
      showOtherReadings: guiding,
    );
  }
}

/// Places the symbol and the text under it. The symbol's box has the same
/// height whatever the chord, so nothing moves between chords.
class _ReadoutFrame extends StatelessWidget {
  const _ReadoutFrame({
    required this.config,
    required this.wrap,
    required this.hero,
    required this.name,
    this.showOtherReadings = false,
  });

  final AppLayoutConfig config;
  final Widget Function(Widget child) wrap;
  final Widget hero;
  final Widget name;
  final bool showOtherReadings;

  @override
  Widget build(BuildContext context) {
    final nameHeight =
        2 *
        readoutTextScaler(context)
            .scale(_nameStyle(context, config).fontSize!) *
        _nameLineHeight;

    return LayoutBuilder(
      builder: (context, constraints) {
        final laneHeight = constraints.maxHeight;
        final double top;
        final double heroHeight;
        if (config.isLandscape) {
          // Centered as if the name always took two lines.
          final textHeight =
              _nameGap +
              nameHeight +
              (config.isStacked ? OtherReadings.lineHeight : 0);
          heroHeight = math.max(
            laneHeight * 0.35,
            math.min(_boxHeight, laneHeight - textHeight),
          );
          top = math.max(0, (laneHeight - heroHeight - textHeight) / 2);
        } else {
          final end = resolveReadoutHeroHeight(
            laneHeight: laneHeight,
            detailHeight: _nameGap + nameHeight + OtherReadings.lineHeight,
          );
          heroHeight = math.min(_boxHeight, end);
          top = end - heroHeight;
        }

        return SingleChildScrollView(
          primary: false,
          padding: EdgeInsets.only(top: top),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              wrap(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: heroHeight, child: hero),
                    const SizedBox(height: _nameGap),
                    name,
                  ],
                ),
              ),
              if (showOtherReadings) OtherReadings(config: config),
            ],
          ),
        );
      },
    );
  }

  /// Slightly more than a line of the symbol, so rounding cannot shrink it.
  double get _boxHeight => config.chordSymbolSize * 1.02;
}

const _nameGap = 10.0;
const _nameLineHeight = 1.25;

TextStyle _nameStyle(BuildContext context, AppLayoutConfig config) =>
    Theme.of(context).textTheme.titleMedium!.copyWith(
      fontSize: 20 * config.readoutTextScale,
      fontWeight: FontWeight.w500,
      height: _nameLineHeight,
      color: Theme.of(context).colorScheme.onSurface,
    );
