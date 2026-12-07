import re
from collections.abc import Iterator


_OPENING = re.compile(r"^((?:[ \t]*>[ \t]?)*)([ \t]*(?:[-+*]|\d+[.)])[ \t]+)? {0,3}(`{3,}|~{3,})([^\r\n]*)$")
_QUOTE = re.compile(r"^[ \t]*>[ \t]?")
_LINE = re.compile(r"[^\r\n]+(?:\r\n|[\n\r]|$)|\r\n|[\n\r]")


def split_fenced_code(text: str) -> Iterator[tuple[str, bool]]:
    """Yield text in order, marking fenced blocks so callers can leave them intact."""
    if "```" not in text and "~~~" not in text:
        yield text, False
        return

    cursor = 0
    start = 0
    closer = None
    quote_depth = 0
    for match in _LINE.finditer(text):
        line = match[0].rstrip("\r\n")
        if closer is not None:
            body = line
            depth = 0
            while depth < quote_depth and (quote := _QUOTE.match(body)):
                body = body[quote.end():]
                depth += 1
            if depth == quote_depth:
                if closer.fullmatch(body):
                    yield text[start:match.end()], True
                    cursor = match.end()
                    closer = None
                continue
            yield text[start:match.start()], True
            cursor = match.start()
            closer = None

        opening = _OPENING.fullmatch(line)
        if opening:
            prefix, list_marker, marker, info = opening.groups()
            if marker[0] == "`" and "`" in info:
                continue
            start = match.start()
            yield text[cursor:start], False
            quote_depth = prefix.count(">")
            max_indent = len(list_marker or "") + 3
            closer = re.compile(rf" {{0,{max_indent}}}{marker[0]}{{{len(marker)},}}[ \t]*")

    if closer is not None:
        yield text[start:], True
    else:
        yield text[cursor:], False
