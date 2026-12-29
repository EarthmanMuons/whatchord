import 'package:whatchord/whatchord.dart';

/// The key as shown and as read aloud. [tonality] is null while an automatic
/// key is still unknown.
({String text, String spoken}) keyLabel(
  Tonality? tonality, {
  required bool auto,
  required bool uncertain,
  required NoteNameSystem noteNameSystem,
}) {
  if (tonality == null) {
    return (
      text: 'No key yet',
      spoken: 'Detected key: not enough evidence yet',
    );
  }
  final text = tonalityDisplayLabel(tonality, noteNameSystem: noteNameSystem);
  final spoken = tonalitySemanticLabel(
    tonality,
    noteNameSystem: noteNameSystem,
  );
  if (!auto) return (text: text, spoken: 'Key: $spoken');
  return (
    text: uncertain ? '$text?' : text,
    spoken: 'Detected key: $spoken${uncertain ? ', uncertain' : ''}',
  );
}
