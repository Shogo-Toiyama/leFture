import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:highlighting/highlighting.dart' as hl;
import 'package:highlighting/languages/all.dart' as languages;
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:markdown/markdown.dart' as md;

const _languageAliases = {
  'py': 'python',
  'python3': 'python',
  'js': 'javascript',
  'ts': 'typescript',
  'c++': 'cpp',
  'cs': 'csharp',
  'c#': 'csharp',
  'html': 'xml',
  'yml': 'yaml',
  'kt': 'kotlin',
  'rb': 'ruby',
  'rs': 'rust',
  'sh': 'bash',
};

const _languageNames = {
  'python': 'Python',
  'java': 'Java',
  'javascript': 'JavaScript',
  'typescript': 'TypeScript',
  'cpp': 'C++',
  'c': 'C',
  'csharp': 'C#',
  'html': 'HTML',
  'xml': 'XML',
  'css': 'CSS',
  'sql': 'SQL',
  'json': 'JSON',
  'yaml': 'YAML',
  'php': 'PHP',
  'kotlin': 'Kotlin',
  'swift': 'Swift',
  'rust': 'Rust',
  'ruby': 'Ruby',
  'bash': 'Bash',
  'sh': 'Shell',
  'shell': 'Shell',
  'text': 'text',
  'plaintext': 'text',
  'txt': 'text',
  'plain': 'text',
};

String _languageId(String language) {
  final id = language.trim().toLowerCase();
  return _languageAliases[id] ?? id;
}

class CodeToken {
  const CodeToken(this.text, this.color);

  final String text;
  final Color? color;
}

const _foreground = (paper: Color(0xff342c27), dark: Color(0xffe3e7ef));
const _muted = (paper: Color(0xff6f655d), dark: Color(0xffa0aabd));

TextStyle codeBlockTextStyle(bool dark) => TextStyle(
  color: dark ? _foreground.dark : _foreground.paper,
  fontFamily: 'Menlo',
  fontFamilyFallback: const [
    'Roboto Mono',
    'Courier',
    'monospace',
    'Arial Unicode',
  ],
  fontSize: 13,
  height: 1.5,
);

List<CodeToken> highlightCode(
  String source,
  String language, {
  bool dark = false,
}) {
  final id = _languageId(language);
  if (!languages.builtinLanguages.containsKey(id)) {
    return [CodeToken(source, null)];
  }

  Color? tokenColor(String? scope) => switch (scope?.split('.').first) {
    'keyword' ||
    'meta' => dark ? const Color(0xffdbaaff) : const Color(0xff7938a8),
    'string' ||
    'regexp' => dark ? const Color(0xff8ce1ad) : const Color(0xff146d4a),
    'number' ||
    'literal' => dark ? const Color(0xffffb880) : const Color(0xffa34a1d),
    'title' ||
    'type' ||
    'built_in' ||
    'attr' ||
    'variable' => dark ? const Color(0xff98caff) : const Color(0xff205f9d),
    'comment' => dark ? const Color(0xfff0a5c9) : const Color(0xff953f66),
    _ => null,
  };

  final tokens = <CodeToken>[];
  void visit(hl.Node node, Color? parentColor) {
    final color = tokenColor(node.className) ?? parentColor;
    final value = node.value;
    if (value != null) {
      tokens.add(CodeToken(value, color));
    }
    for (final child in node.children) {
      visit(child, color);
    }
  }

  visit(hl.highlight.parse(source, languageId: id).rootNode, null);
  return tokens.map((token) => token.text).join() == source
      ? tokens
      : [CodeToken(source, null)];
}

class CodeBlock extends StatefulWidget {
  const CodeBlock({
    super.key,
    required this.source,
    this.language = '',
    this.dark = false,
    this.copyEnabled = true,
    this.body,
  });

  final String source;
  final String language;
  final bool dark;
  final bool copyEnabled;
  final Widget? body;

  @override
  State<CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<CodeBlock> {
  Timer? _timer;
  bool _copied = false;

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.source));
    } on PlatformException {
      return;
    }
    if (!mounted) return;
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.dark;
    final muted = dark ? _muted.dark : _muted.paper;
    final l10n = AppLocalizations.of(context);
    final language = widget.language;
    final label =
        _languageNames[language.toLowerCase()] ??
        _languageNames[_languageId(language)] ??
        language;
    final style = codeBlockTextStyle(dark);
    // Flutter gives a final line ending its own visible line. Keep it in the
    // clipboard, but only show the blank lines that precede it.
    final displayed = widget.source.replaceFirst(
      RegExp(r'(?:\r\n|[\r\n])$'),
      '',
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? const Color(0xff181d28) : const Color(0xfff8f5ef),
        border: Border.all(
          color: dark ? const Color(0xff343d4e) : const Color(0xffe2d9cd),
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectionContainer.disabled(
            child: Padding(
              padding: const EdgeInsets.only(left: 13, right: 4, top: 1),
              child: SizedBox(
                height: 36,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: style.copyWith(
                          color: muted,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ),
                    if (widget.copyEnabled)
                      IconButton(
                        constraints: const BoxConstraints.tightFor(
                          width: 40,
                          height: 36,
                        ),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.standard,
                        tooltip: _copied
                            ? l10n.codeBlockCopied
                            : l10n.codeBlockCopy,
                        iconSize: 14,
                        onPressed: _copy,
                        color: _copied
                            ? (dark
                                  ? const Color(0xff8ce1ad)
                                  : const Color(0xff146d4a))
                            : muted,
                        icon: Icon(
                          _copied
                              ? Icons.check_rounded
                              : Icons.content_copy_rounded,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 0, 13, 13),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child:
                  widget.body ??
                  Text.rich(
                    TextSpan(
                      children: [
                        for (final token in highlightCode(
                          displayed,
                          language,
                          dark: dark,
                        ))
                          TextSpan(
                            text: token.text,
                            style: TextStyle(color: token.color),
                          ),
                      ],
                    ),
                    style: style,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

// Keeps markdown's text and annotation offsets intact and records whether a
// fence has closed. The latter is needed for copying during Chat streaming.
class CodeFenceSyntax extends md.FencedCodeBlockSyntax {
  const CodeFenceSyntax({this.markdown});

  final String? markdown;

  static final _lineBreak = RegExp(r'\r\n|\n|\r');
  static final _endsWithLineBreak = RegExp(r'[\r\n]$');

  @override
  md.Node parse(md.BlockParser parser) {
    final opener = parser.current;
    final marker = RegExp(
      r'^ {0,3}(`{3,}|~{3,})',
    ).firstMatch(opener.content)?.group(1);
    final element = super.parse(parser) as md.Element;
    if (marker == null) return element;
    parser.retreat();
    final last = parser.current;
    parser.advance();
    final closed =
        !identical(last, opener) &&
        RegExp(
          '^ {0,3}${marker[0]}{${marker.length},}[ \\t]*\$',
        ).hasMatch(last.content);
    final text = element.textContent;
    final input = markdown;
    final endsWithLineBreak =
        input == null || _endsWithLineBreak.hasMatch(input);
    final lineBreak = _lineBreak.firstMatch(input ?? '')?.group(0) ?? '\n';
    final body =
        !closed && parser.isDone && !endsWithLineBreak && text.endsWith('\n')
        ? text.substring(0, text.length - 1)
        : text;
    element.attributes['fenced'] = closed ? 'closed' : 'open';
    element.attributes['source'] =
        body.isEmpty &&
            closed &&
            parser.lines.indexOf(last) - parser.lines.indexOf(opener) > 1
        ? lineBreak
        : body.replaceAll('\n', lineBreak);
    return element;
  }
}

class MarkdownCodeBlockData {
  const MarkdownCodeBlockData(this.source, this.language, this.closed);

  final String source;
  final String language;
  final bool closed;

  static MarkdownCodeBlockData? fromElement(md.Element element) {
    final source = element.attributes['source'];
    final code = element.children?.firstOrNull;
    if (source == null || code is! md.Element) return null;
    final className = code.attributes['class'] ?? '';
    final language = className.startsWith('language-')
        ? className.substring(9)
        : '';
    return MarkdownCodeBlockData(
      source,
      language,
      element.attributes['fenced'] == 'closed',
    );
  }
}

class CodeBlockBuilder extends MarkdownElementBuilder {
  CodeBlockBuilder({this.dark = false, this.streaming = false});

  final bool dark;
  final bool streaming;

  @override
  Widget visitText(md.Text text, TextStyle? preferredStyle) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Text(text.text, style: codeBlockTextStyle(dark)),
    );
  }

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final data = MarkdownCodeBlockData.fromElement(element);
    if (data == null) return null;
    return CodeBlock(
      source: data.source,
      language: data.language,
      dark: dark,
      copyEnabled: !streaming || data.closed,
    );
  }
}
