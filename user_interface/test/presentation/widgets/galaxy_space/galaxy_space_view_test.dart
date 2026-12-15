// 星空View を実際に組み立てて、星が描かれること・「銀河へ戻る」で閉じることを確かめる(データは作り物)。

import 'dart:convert';
import 'dart:io';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/galaxy/galaxy_space_provider.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/galaxy_space/galaxy_space_view.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_engine.dart';
import 'package:lefture/presentation/widgets/galaxy_space/star_painter.dart';

import '../../../core/galaxy_space/golden_data.dart';

void main() {
  testWidgets('warps in, shows the sky, and warps out with the back button', (tester) async {
    final golden = jsonDecode(File('test/core/galaxy_space/golden.json').readAsStringSync()) as Map<String, dynamic>;
    final data = GalaxySpaceData(
      [for (final s in golden['stars'] as List) goldenStar(s as Map)],
      [for (final g in golden['groups'] as List) goldenGroup(g as Map)],
    );
    var exits = 0;
    await tester.pumpWidget(ProviderScope(
      overrides: [galaxySpaceProvider.overrideWith((ref) => Stream.value(data))],
      child: MaterialApp(
        locale: const Locale('ja'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GalaxySpaceView(warpPoints: const [], onExited: () => exits++),
      ),
    ));
    // ワープ(1.1秒)が終わるまで
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('星を読み込んでいます…'), findsNothing);
    await tester.tap(find.text('銀河へ戻る'));
    await tester.pump(const Duration(milliseconds: 16));
    expect(exits, 0, reason: 'the reverse warp runs first');
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(exits, 1);
  });

  // 図鑑と詳細カード(F5)。スマホ幅と広い画面で、操作して絵も書き出す(tools/galaxy_space/compare/out/ui_*.png)
  for (final (name, size) in const [('phone', Size(390, 844)), ('wide', Size(1280, 800))]) {
    testWidgets('index and detail cards ($name)', (tester) async {
      final golden = jsonDecode(File('test/core/galaxy_space/golden.json').readAsStringSync()) as Map<String, dynamic>;
      final data = GalaxySpaceData(
        [for (final s in golden['stars'] as List) goldenStar(s as Map)],
        [for (final g in golden['groups'] as List) goldenGroup(g as Map)],
      );
      final font = [File('/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc'), File('/System/Library/Fonts/Hiragino Sans GB.ttc')]
          .firstWhere((f) => f.existsSync(), orElse: () => File(''));
      String? family;
      if (font.existsSync()) {
        final bytes = font.readAsBytesSync();
        await tester.runAsync(() => (FontLoader('Hiragino')..addFont(Future.value(ByteData.sublistView(bytes)))).load());
        family = 'Hiragino';
        SpaceEngine.debugLabelFontFamily = family;
      }
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final shot = GlobalKey();
      await tester.pumpWidget(ProviderScope(
        overrides: [galaxySpaceProvider.overrideWith((ref) => Stream.value(data))],
        child: MaterialApp(
          theme: ThemeData(fontFamily: family),
          locale: const Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RepaintBoundary(key: shot, child: GalaxySpaceView(warpPoints: const [], onExited: () {})),
        ),
      ));
      Future<void> settle([int frames = 90]) async {
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        for (var k = 0; k < 200 && starImagesBusy; k++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        }
        await tester.pump(const Duration(milliseconds: 16));
      }

      Future<void> save(String step) async {
        final dir = Directory('../tools/galaxy_space/compare/out');
        if (!dir.existsSync()) return;
        final boundary = shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await tester.runAsync(() => boundary.toImage());
        final bytes = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
        File('${dir.path}/ui_${name}_$step.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      await settle();
      expect(tester.takeException(), isNull);
      await save('0_enter');

      final stars = data.stars;
      final latest = ([...stars]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt))).first;
      if (name == 'phone') {
        // 星タブを押すとシートが半分まで上がる
        await tester.tap(find.textContaining('星 ').first);
        await settle(30);
      }
      expect(find.text(latest.title), findsOneWidget);
      await save('1_index');

      // 一覧の星を押す → 詳細カード
      await tester.tap(find.text(latest.title));
      await settle(90);
      expect(tester.takeException(), isNull);
      expect(find.text('閉じる'), findsNothing); // ボタンの文字ではなくツールチップ
      expect(find.byTooltip('閉じる'), findsOneWidget);
      await save('2_star_card');

      // スマホ: はじめは名前とまとめだけ(続きの頭が薄く見え、「続きを見る」が出る)。
      // 上へスワイプで残りが出て、下へスワイプで戻る。「続きを見る」を押しても開く
      final more = find.text('続きを見る');
      if (name == 'phone') {
        expect(more, findsOneWidget);
        await tester.fling(find.text(latest.title).last, const Offset(0, -200), 1000);
        await settle(40);
        expect(more, findsNothing);
        expect(find.text('性格・クセ'), findsOneWidget);
        await save('2b_star_card_open');
        await tester.fling(find.text(latest.title).last, const Offset(0, 200), 1000);
        await settle(40);
        expect(more, findsOneWidget);
        await tester.tap(more);
        await settle(40);
        expect(more, findsNothing);
        await tester.fling(find.text(latest.title).last, const Offset(0, 200), 1000);
        await settle(40);
      } else {
        expect(more, findsNothing);
      }

      // 星座タブ → 星座を押す → 星座のカード
      final con = data.groups.firstWhere((g) => g.kind.name == 'constellation');
      if (name == 'phone') {
        await tester.tap(find.byTooltip('閉じる'));
        await settle(10);
      }
      await tester.tap(find.textContaining('星座 ').first);
      await settle(30);
      await tester.tap(find.text(con.name).first);
      await settle(90);
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('閉じる'), findsOneWidget);
      await save('3_group_card');

      // カードの仲間の星を押す → その星のカード
      final member = stars.firstWhere((s) => s.id == con.members.first.starId);
      await tester.tap(find.text(member.title).last);
      await settle(90);
      expect(tester.takeException(), isNull);
      await save('4_member_card');
    });
  }
}
