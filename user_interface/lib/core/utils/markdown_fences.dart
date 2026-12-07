// Protect fenced blocks from text replacements made before Markdown rendering.
final _line = RegExp(r'[^\r\n]+(?:\r\n|[\n\r]|$)|\r\n|[\n\r]');
final _lineEnding = RegExp(r'\r\n$|[\r\n]$');
final _quote = RegExp(r'^[ \t]*>[ \t]?');
final _openingFence = RegExp(
  r'^((?:[ \t]*>[ \t]?)*)([ \t]*(?:[-+*]|\d+[.)])[ \t]+)? {0,3}(`{3,}|~{3,})([^\r\n]*)$',
);

Iterable<({int start, int end})> fencedCodeRanges(String markdown) sync* {
  if (!markdown.contains('```') && !markdown.contains('~~~')) return;
  ({int start, RegExp closer, int quoteDepth})? active;
  for (final match in _line.allMatches(markdown)) {
    final line = match[0]!.replaceFirst(_lineEnding, '');
    if (active != null) {
      var body = line;
      var depth = 0;
      while (depth < active.quoteDepth && _quote.hasMatch(body)) {
        body = body.replaceFirst(_quote, '');
        depth++;
      }
      if (depth == active.quoteDepth) {
        if (active.closer.hasMatch(body)) {
          yield (start: active.start, end: match.end);
          active = null;
        }
        continue;
      }
      yield (start: active.start, end: match.start);
      active = null;
    }
    final opening = _openingFence.firstMatch(line);
    if (opening == null) continue;
    final marker = opening[3]!;
    if (marker.startsWith('`') && opening[4]!.contains('`')) continue;
    final maxIndent = (opening[2]?.length ?? 0) + 3;
    active = (
      start: match.start,
      closer: RegExp('^ {0,$maxIndent}${marker[0]}{${marker.length},}[ \\t]*\$'),
      quoteDepth: opening[1]!.split('>').length - 1,
    );
  }
  if (active != null) yield (start: active.start, end: markdown.length);
}

String mapOutsideCodeFences(
  String markdown,
  String Function(String) transform,
) {
  var cursor = 0;
  final result = StringBuffer();
  for (final fence in fencedCodeRanges(markdown)) {
    result
      ..write(transform(markdown.substring(cursor, fence.start)))
      ..write(markdown.substring(fence.start, fence.end));
    cursor = fence.end;
  }
  result.write(transform(markdown.substring(cursor)));
  return result.toString();
}
