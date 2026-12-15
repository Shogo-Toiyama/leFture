// Web の星空(spaceEngine.ts)と同じデータ・カメラ・フレームで Flutter の星空を描き、PNG に書き出す(目で見比べる用)。
// 先に `node tools/galaxy_space/compare/run.mjs`(リポジトリの直下で)を実行すると、Web の画像と poses.json ができる。
// poses.json が無ければ何もしない。

import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/core/galaxy_space/space_layout.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_engine.dart';
import 'package:lefture/presentation/widgets/galaxy_space/nebula_atlas.dart';
import 'package:lefture/presentation/widgets/galaxy_space/star_painter.dart';

import 'golden_data.dart';

void main() {
  const outDir = '../tools/galaxy_space/compare/out';
  final posesFile = File('$outDir/poses.json');

  testWidgets('render like the web', (tester) async {
    if (!posesFile.existsSync()) return;
    final cfg = jsonDecode(posesFile.readAsStringSync()) as Map<String, dynamic>;
    final golden = jsonDecode(File('test/core/galaxy_space/golden.json').readAsStringSync()) as Map<String, dynamic>;
    final stars = [for (final s in golden['stars'] as List) goldenStar(s as Map)];
    final groups = [for (final g in golden['groups'] as List) goldenGroup(g as Map)];
    // 名札は Web と同じ書体(ヒラギノ角ゴシック)で。無ければテスト用の書体のまま
    final hiragino = [File('/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc'), File('/System/Library/Fonts/Hiragino Sans GB.ttc')].firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (hiragino.existsSync()) {
      final bytes = hiragino.readAsBytesSync();
      await tester.runAsync(() => (FontLoader('Hiragino')..addFont(Future.value(ByteData.sublistView(bytes)))).load());
      SpaceEngine.debugLabelFontFamily = 'Hiragino';
    }
    final w = (cfg['W'] as num).toDouble();
    final h = (cfg['H'] as num).toDouble();
    final frames = cfg['FRAMES'] as int;
    final frameMs = (cfg['FRAME_MS'] as num).toDouble();
    final layoutStars = (golden['layout'] as Map)['stars'] as List;
    final ws = ((golden['layout'] as Map)['WS'] as num).toDouble();

    for (final pose in cfg['POSES'] as List) {
      final engine = SpaceEngine(onSelect: (_) {}, onRequestExit: () {})
        ..viewRect = (() => Rect.fromLTWH(0, 0, w, h))
        ..blockedRects = (() => const <Rect>[]);
      engine.setStars(stars, groups, nowMs: golden['now'] as int);
      var clock = 0.0;
      ui.Image? image;
      Future<void> step({bool keep = false}) async {
        clock += frameMs;
        engine.tick(Duration(microseconds: (clock * 1000).round()));
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec);
        canvas.drawColor(const Color(0xFF000000), BlendMode.src);
        engine.paint(canvas, Size(w, h));
        final pic = rec.endRecording();
        // 表面の模様・光条の画像は非同期で作られるので、最初のフレームのあとでそろうのを待つ
        // 星雲のモヤの絵(アトラス)も別スレッドで作られる
        for (var k = 0; k < 400 && (starImagesBusy || NebulaAtlas.busy); k++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        }
        if (keep) image = await tester.runAsync(() => pic.toImage(w.round(), h.round()));
        pic.dispose();
      }

      final warp = pose['warp'] as String?;
      if (warp != null) {
        final points = [
          for (final p in cfg['WARP'] as List)
            WarpPoint(
              (p['x'] as num).toDouble(),
              (p['y'] as num).toDouble(),
              [for (final c in p['col'] as List) (c as num).toDouble()],
              (p['a'] as num).toDouble(),
              (p['s'] as num).toDouble(),
            ),
        ];
        engine.warpIn(points);
        if (warp == 'out') {
          while (!engine.isSpace) {
            await step();
          }
          engine.warpOut();
        }
        final n = (((pose['u'] as num).toDouble()) / (frameMs / 1000)).round();
        for (var i = 1; i <= n; i++) {
          await step(keep: i == n);
        }
      } else {
        engine.debugEnterSpace();
        final si = pose['star'] as int?;
        final p = si == null ? const [0, 0, 0] : (layoutStars[si] as Map)['pos'] as List;
        engine.debugSetCamera(
          V3((p[0] as num).toDouble(), (p[1] as num).toDouble(), (p[2] as num).toDouble()),
          (pose['yaw'] as num).toDouble(),
          (pose['pitch'] as num).toDouble(),
          (pose['dist'] as num).toDouble() * (si == null ? ws : 1),
        );
        final gi = pose['group'] as int?;
        if (gi != null && pose['back'] == true) {
          // 星座の真裏から(Web と同じ置き方)
          final sg = layoutSpace(stars, groups, golden['now'] as int).groups.firstWhere((g) => g.g.id == groups[gi].id);
          final n = sg.normal;
          engine.debugSetCamera(sg.center, math.atan2(n.x, n.z), math.asin(n.y.clamp(-1.0, 1.0)), sg.s * 3.2);
          for (var i = 1; i <= frames; i++) {
            await step(keep: i == frames);
          }
        } else if (gi != null) {
          // 星雲・星座を選んで、そこへ飛び終わるまで(Web と同じ手順)
          final groupFrames = cfg['GROUP_FRAMES'] as int;
          await step();
          engine.selectGroup(groups[gi].id);
          for (var i = 2; i <= groupFrames; i++) {
            await step(keep: i == groupFrames);
          }
        } else {
          for (var i = 1; i <= frames; i++) {
            await step(keep: i == frames);
          }
        }
      }
      final bytes = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
      File('$outDir/flutter_${pose['name']}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      engine.dispose();
    }
  });
}
