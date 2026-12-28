/// Pairs each tone of one row with the tone that takes its place in the next.
///
/// Tones pair up in order, so only the difference in length is left over. The
/// leftovers fall where the most pitches stay put, or else at the end. Pairs
/// hold indexes into [from] and [to], with null for a tone added or removed.
List<(int? from, int? to)> pairTones(List<int> from, List<int> to) {
  final growing = to.length >= from.length;
  final (short, long) = growing ? (from, to) : (to, from);
  final extra = long.length - short.length;

  // kept[i][skipped]: the most pitches that can stay put from short[i] on.
  final kept = [
    for (var i = 0; i <= short.length; i++) List.filled(extra + 1, 0),
  ];
  int ifPaired(int i, int skipped) =>
      kept[i + 1][skipped] + (short[i] == long[i + skipped] ? 1 : 0);
  for (var i = short.length - 1; i >= 0; i--) {
    for (var skipped = extra; skipped >= 0; skipped--) {
      final paired = ifPaired(i, skipped);
      final skip = skipped < extra ? kept[i][skipped + 1] : 0;
      kept[i][skipped] = paired >= skip ? paired : skip;
    }
  }

  final pairs = <(int?, int?)>[];
  var i = 0;
  var skipped = 0;
  while (i + skipped < long.length) {
    final at = i + skipped;
    if (i < short.length && ifPaired(i, skipped) == kept[i][skipped]) {
      pairs.add(growing ? (i, at) : (at, i));
      i++;
    } else {
      pairs.add(growing ? (null, at) : (at, null));
      skipped++;
    }
  }
  return pairs;
}
