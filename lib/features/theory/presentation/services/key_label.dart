import 'package:whatchord/whatchord.dart';

/// The key as shown and as read aloud. [tonality] is null while an automatic
/// key is still unknown. The spoken form starts with the words on screen, which
/// are what Voice Control listens for.
({String text, String spoken}) keyLabel(
  Tonality? tonality, {
  required bool auto,
  required bool uncertain,
  required NoteNameSystem noteNameSystem,
}) {
  if (tonality == null) {
    return (text: 'No key yet', spoken: 'No key yet, still listening');
  }
  final text = tonalityDisplayLabel(tonality, noteNameSystem: noteNameSystem);
  final spoken = tonalitySemanticLabel(
    tonality,
    noteNameSystem: noteNameSystem,
  );
  if (!auto) return (text: text, spoken: '$spoken, key');
  return (
    text: uncertain ? '$text?' : text,
    spoken: '$spoken, detected key${uncertain ? ', uncertain' : ''}',
  );
}
