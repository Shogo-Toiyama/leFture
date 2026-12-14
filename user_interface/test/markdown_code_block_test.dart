import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/ai_chat/chat_colors.dart';
import 'package:lefture/presentation/widgets/ai_chat/chat_markdown.dart';
import 'package:lefture/presentation/widgets/code_block.dart';
import 'package:lefture/presentation/widgets/markdown_annotation_builder.dart';

Widget _app(Widget body) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: Scaffold(body: body),
);

const _source = '\tprint("<tag> & [2]")  \n\n# keep whitespace\n';
const _code = '~~~python\n$_source~~~';

void main() {
  test('comments use the shared palette in both themes', () {
    expect(
      highlightCode('# explanation', 'python').first.color,
      const Color(0xff953f66),
    );
    expect(
      highlightCode('// explanation', 'java', dark: true).first.color,
      const Color(0xfff0a5c9),
    );
  });

  test('syntax tokens retain the full source', () {
    for (final language in ['Python', 'Java', 'unknown-language']) {
      final tokens = highlightCode(_source, language);
      expect(tokens.map((token) => token.text).join(), _source);
      expect(
        tokens.any((token) => token.color != null),
        language != 'unknown-language',
      );
    }
  });

  testWidgets(
    'copies the code body and shows success only after clipboard write',
    (tester) async {
      String? clipboard;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tester.pumpWidget(
        _app(
          const ChatMarkdown(
            markdown: "$_code\n\n~~~text\n'\$x [2] ⟦1.2⟧'",
            streaming: true,
            colors: ChatColors.universe,
          ),
        ),
      );
      expect(find.byType(CodeBlock), findsNWidgets(2));
      expect(find.byTooltip('Copy code'), findsOneWidget);
      await tester.tap(find.byTooltip('Copy code'));
      await tester.pump();
      expect(clipboard, _source);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byIcon(Icons.content_copy_rounded), findsOneWidget);
    },
  );

  testWidgets(
    'annotated Markdown builds one code body and retains following text',
    (tester) async {
      final builder = MarkdownAnnotationBuilder(annotations: const []);
      addTearDown(builder.dispose);
      await tester.pumpWidget(
        _app(
          MarkdownBody(
            data: '$_code\n\nFollowing paragraph.',
            blockSyntaxes: const [CodeFenceSyntax()],
            builders: annotationMarkdownBuilders(builder),
          ),
        ),
      );
      expect(find.byType(CodeBlock), findsOneWidget);
      expect(find.text(_source, findRichText: true), findsOneWidget);
      expect(find.text('Following paragraph.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  final previewPath = Platform.environment['CODE_BLOCK_FLUTTER_PREVIEW'];
  if (previewPath != null) {
    testWidgets('render Flutter preview', (tester) async {
      for (final (family, variable) in [
        ('Menlo', 'CODE_BLOCK_PREVIEW_FONT'),
        ('MaterialIcons', 'CODE_BLOCK_ICON_FONT'),
        ('Arial Unicode', 'CODE_BLOCK_FALLBACK_FONT'),
      ]) {
        final bytes = File(
          Platform.environment[variable]!,
        ).readAsBytesSync().buffer.asByteData();
        await (FontLoader(family)..addFont(Future.value(bytes))).load();
      }
      const snapshot = Key('code-block-preview');
      await tester.binding.setSurfaceSize(const Size(1040, 560));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          RepaintBoundary(
            key: snapshot,
            child: Row(
              children: [
                for (final dark in [false, true])
                  Expanded(
                    child: ColoredBox(
                      color: dark
                          ? const Color(0xff11151e)
                          : const Color(0xfffffaf3),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          children: [
                            CodeBlock(
                              dark: dark,
                              language: 'python',
                              source:
                                  '# Project onto a unit vector to get the signed distance.\n# Keep the sign to distinguish direction.\ndef project(vector, direction):\n    return sum(a * b for a, b in zip(vector, direction))\n\nlabel = "projection"\n',
                            ),
                            const SizedBox(height: 10),
                            CodeBlock(
                              dark: dark,
                              language: 'java',
                              source:
                                  '// Missing labels count as zero.\nstatic int count(List<String> labels) {\n    return labels == null ? 0 : labels.size();\n}\n',
                            ),
                            const SizedBox(height: 10),
                            CodeBlock(
                              dark: dark,
                              source:
                                  '\tstep 1: compare [2] with [[3]] and \$x  \n\n\tstep 2: keep <tag> & whitespace exactly\n',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(snapshot),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final data = (await image.toByteData(format: ImageByteFormat.png))!;
        await File(previewPath).writeAsBytes(data.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
