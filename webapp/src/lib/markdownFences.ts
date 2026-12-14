// Protect entire fenced blocks when applying text replacements before rendering.
const OPENING_FENCE = /^((?:[ \t]*>[ \t]?)*)([ \t]*(?:[-+*]|\d+[.)])[ \t]+)? {0,3}(`{3,}|~{3,})([^\r\n]*)$/;

export function fencedCodeRanges(markdown: string): Array<{ start: number; end: number }> {
  if (!markdown.includes('```') && !markdown.includes('~~~')) return [];
  const ranges: Array<{ start: number; end: number }> = [];
  let active: { start: number; closer: RegExp; quoteDepth: number } | undefined;
  for (const match of markdown.matchAll(/[^\r\n]+(?:\r\n|[\n\r]|$)|\r\n|[\n\r]/g)) {
    const line = match[0].replace(/\r\n$|[\r\n]$/, '');
    const start = match.index!;
    if (active) {
      let body = line;
      let depth = 0;
      while (depth < active.quoteDepth && /^[ \t]*>[ \t]?/.test(body)) {
        body = body.replace(/^[ \t]*>[ \t]?/, '');
        depth++;
      }
      if (depth === active.quoteDepth) {
        if (active.closer.test(body)) {
          ranges.push({ start: active.start, end: start + match[0].length });
          active = undefined;
        }
        continue;
      }
      ranges.push({ start: active.start, end: start });
      active = undefined;
    }
    const opening = OPENING_FENCE.exec(line);
    if (opening) {
      const [, quotes, list, marker, info] = opening;
      if (marker[0] === '`' && info.includes('`')) continue;
      active = {
        start,
        closer: new RegExp(`^ {0,${(list?.length ?? 0) + 3}}${marker[0]}{${marker.length},}[ \\t]*$`),
        quoteDepth: quotes.split('>').length - 1,
      };
    }
  }
  if (active) ranges.push({ start: active.start, end: markdown.length });
  return ranges;
}

export function mapOutsideCodeFences(markdown: string, transform: (text: string) => string): string {
  let cursor = 0;
  let result = '';
  for (const { start, end } of fencedCodeRanges(markdown)) {
    result += transform(markdown.slice(cursor, start)) + markdown.slice(start, end);
    cursor = end;
  }
  return result + transform(markdown.slice(cursor));
}
