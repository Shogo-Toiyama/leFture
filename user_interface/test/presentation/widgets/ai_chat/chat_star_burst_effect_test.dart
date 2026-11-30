// Learning Galaxy: 入力欄の「星の誕生エフェクト」が、合図で描かれて消えること。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/chat/chat_star_burst.dart';
import 'package:lefture/presentation/widgets/ai_chat/chat_colors.dart';
import 'package:lefture/presentation/widgets/ai_chat/chat_star_burst_effect.dart';

Finder _burstPaint() => find.descendant(
      of: find.byType(ChatStarBurstEffect),
      matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter != null),
    );

Future<ProviderContainer> _pumpEffect(WidgetTester tester, ChatColors colors, {bool reduceMotion = false}) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 360,
                height: 48,
                child: ChatStarBurstEffect(colors: colors, child: const ColoredBox(color: Colors.black12)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return container;
}

void main() {
  for (final entry in {'universe': ChatColors.universe, 'paper': ChatColors.paper}.entries) {
    testWidgets('${entry.key}: 合図が来たら描いて、終わったら消える', (tester) async {
      final container = await _pumpEffect(tester, entry.value);
      expect(_burstPaint(), findsNothing);

      container.read(chatStarBurstProvider.notifier).fire(5);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(_burstPaint(), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);

      await tester.pump(const Duration(milliseconds: 2000));
      expect(_burstPaint(), findsNothing);
    });
  }

  testWidgets('「動きを減らす」設定でも描けて、例外が出ない', (tester) async {
    final container = await _pumpEffect(tester, ChatColors.paper, reduceMotion: true);
    container.read(chatStarBurstProvider.notifier).fire(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
    expect(_burstPaint(), findsNothing);
  });
}
