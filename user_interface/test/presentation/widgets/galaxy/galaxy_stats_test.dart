// Learning Galaxy: 銀河ページの「これまでの活動」カードと Stats 詳細シートの表示。
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/galaxy/galaxy_activity_stats_provider.dart';
import 'package:lefture/application/galaxy/galaxy_star_count_provider.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_activity_stats_repository.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_activity_card.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_stats_sheet.dart';

/// 通信しない、活動の数の偽物。reloadAll が呼ばれた回数を数える。
class _FakeActivity extends GalaxyActivityStatsNotifier {
  static int reloads = 0;

  @override
  GalaxyActivityStats? build() => _stats;

  @override
  Future<void> reloadAll() async => reloads++;
}

class _FixedBySource extends GalaxyStarBySourceNotifier {
  @override
  Map<String, int>? build() => const {'lecture': 110, 'chat': 430};
}

class _FixedCount extends GalaxyStarCountNotifier {
  @override
  int? build() => 540;

  @override
  Future<void> refresh() async {}
}

const _stats = GalaxyActivityStats(lectureCount: 1234, lectureSeconds: 77400, chatMessageCount: 3100); // 21.5時間

Widget _app(Locale locale, Widget Function(BuildContext) body) => ProviderScope(
      overrides: [
        galaxyStarCountProvider.overrideWith(_FixedCount.new),
        galaxyStarBySourceProvider.overrideWith(_FixedBySource.new),
        galaxyActivityStatsProvider.overrideWith(_FakeActivity.new),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: Builder(builder: body)),
      ),
    );

void main() {
  _reloadTests();
  test('授業の時間は、秒を時間にして出す', () {
    expect(_stats.lectureHours, closeTo(21.5, 1e-9));
  });

  testWidgets('カードに、授業の数と時間・チャットの数が出る(日本語)', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(_app(
      const Locale('ja'),
      (_) => GalaxyActivityCard(stats: _stats, onMore: () => tapped++),
    ));
    expect(find.text('これまでの活動'), findsOneWidget);
    expect(find.text('受けた授業'), findsOneWidget);
    expect(find.textContaining('1,234'), findsOneWidget);
    expect(find.text('21.5 時間'), findsOneWidget);
    expect(find.text('チャット'), findsOneWidget);
    expect(find.textContaining('3,100'), findsOneWidget);
    // データの無い項目(日記・星座・星雲)は出さない
    expect(find.textContaining('日記'), findsNothing);
    expect(find.textContaining('星座'), findsNothing);
    await tester.tap(find.text('くわしく'));
    expect(tapped, 1);
  });

  testWidgets('英語でも出る', (tester) async {
    await tester.pumpWidget(_app(const Locale('en'), (_) => GalaxyActivityCard(stats: _stats, onMore: () {})));
    expect(find.text('Activity so far'), findsOneWidget);
    expect(find.text('21.5 hours'), findsOneWidget);
    expect(find.text('Messages you sent'), findsOneWidget);
  });

  testWidgets('Stats 詳細に、星の内訳・講義・チャットが並び、時間の注意書きが出る', (tester) async {
    await tester.pumpWidget(_app(
      const Locale('ja'),
      (context) => TextButton(
        onPressed: () => showGalaxyStatsSheet(context, stats: _stats),
        child: const Text('open'),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('集めた星'), findsOneWidget);
    expect(find.text('540 個'), findsOneWidget);
    expect(find.text('講義から'), findsOneWidget);
    expect(find.text('110 個'), findsOneWidget);
    expect(find.text('チャットから'), findsOneWidget);
    expect(find.text('430 個'), findsOneWidget);
    expect(find.text('授業の時間'), findsOneWidget);
    expect(find.text('21.5 時間'), findsOneWidget);
    expect(find.text('時間は、音声の長さが分かっている講義だけの合計です。'), findsOneWidget);
    expect(find.text('送ったメッセージ'), findsOneWidget);

    await tester.tap(find.text('閉じる'));
    await tester.pumpAndSettle();
    expect(find.text('Stats'), findsNothing);
  });
}

void _reloadTests() {
  testWidgets('カードの更新ボタンで、取り直しが1回呼ばれる', (tester) async {
    _FakeActivity.reloads = 0;
    await tester.pumpWidget(_app(const Locale('ja'), (_) => GalaxyActivityCard(stats: _stats, onMore: () {})));
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pumpAndSettle();
    expect(_FakeActivity.reloads, 1);
  });

  testWidgets('Stats 詳細にも更新ボタンがあり、押すと取り直しが呼ばれる', (tester) async {
    _FakeActivity.reloads = 0;
    await tester.pumpWidget(_app(
      const Locale('ja'),
      (context) => TextButton(onPressed: () => showGalaxyStatsSheet(context, stats: _stats), child: const Text('open')),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pumpAndSettle();
    expect(_FakeActivity.reloads, 1);
  });
}
