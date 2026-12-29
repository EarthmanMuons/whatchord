import 'package:meta/meta.dart';
import 'package:whatchord/whatchord.dart';

/// UI-facing identity produced by analysis, depending on input cardinality.
///
/// - 1 note -> [NoteDisplay].
/// - 2 notes -> [IntervalDisplay].
/// - 3+ notes -> [ChordDisplay].
@immutable
sealed class IdentityDisplay {
  const IdentityDisplay({
    required this.longLabel,
    String? semanticLabel,
    this.secondaryLabel,
    this.debugText,
  }) : semanticLabel = semanticLabel ?? longLabel;

  /// User-facing explanation shown in analysis details.
  ///
  /// Examples:
  /// - "C major seventh"
  /// - "F♯ half-diminished seventh over A"
  /// - "Perfect fifth"
  final String longLabel;

  /// Plain-English label for accessibility.
  final String semanticLabel;

  /// Optional second-line label (e.g., "Note", "Interval · above C", "1st inversion").
  final String? secondaryLabel;

  /// The full report shown and copied from Analysis Details, when there is one.
  final String? debugText;
}

@immutable
final class NoteDisplay extends IdentityDisplay {
  const NoteDisplay({
    required this.noteName,
    required super.longLabel,
    super.secondaryLabel,
    super.debugText,
  });

  final String noteName;
}

@immutable
final class IntervalDisplay extends IdentityDisplay {
  const IntervalDisplay({
    required this.lowerName,
    required this.upperName,
    required super.longLabel,
    super.secondaryLabel,
    super.debugText,
  });

  /// Names of the two notes, spelled to fit the interval.
  final String lowerName;
  final String upperName;
}

@immutable
final class ChordDisplay extends IdentityDisplay {
  const ChordDisplay({
    required this.chordName,
    required this.bassName,
    required this.symbol,
    required super.longLabel,
    super.semanticLabel,
    super.secondaryLabel,
    super.debugText,
  });

  /// The long name without its bass.
  final String chordName;

  /// The bass in words, such as "slash B♯", or null in root position.
  final String? bassName;

  final ChordSymbol symbol;
}
