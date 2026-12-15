// 星座は裏からも見える(絵と線が描かれる)ことを確かめる。
// 表と真裏から描いて、どちらでも星座が見えている(見え方が 1)ことを見る。
// 絵は tools/galaxy_space/compare/out/flutter_constellation_back.png にも書き出す(そのフォルダがあるときだけ)。

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/core/galaxy_space/space_layout.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_engine.dart';

import 'golden_data.dart';

void main() {
  testWidgets('a constellation is drawn when seen from behind', (tester) async {
    final golden = jsonDecode(File('test/core/galaxy_space/golden.json').readAsStringSync()) as Map<String, dynamic>;
    final stars = [for (final s in golden['stars'] as List) goldenStar(s as Map)];
    final groups = [for (final g in golden['groups'] as List) goldenGroup(g as Map)];
    final now = golden['now'] as int;
    final con = layoutSpace(stars, groups, now).groups.firstWhere((g) => g.g.kind == GalaxyGroupKind.constellation);
    const w = 390.0, h = 844.0;

    Future<(ui.Image, double)> render(V3 f) async {
      final engine = SpaceEngine(onSelect: (_) {}, onRequestExit: () {})
        ..viewRect = (() => const Rect.fromLTWH(0, 0, w, h))
        ..blockedRects = (() => const <Rect>[]);
      engine
        ..setStars(stars, groups, nowMs: now)
        ..debugEnterSpace()
        ..debugSetCamera(con.center, math.atan2(f.x, f.z), math.asin(f.y.clamp(-1.0, 1.0)), con.s * 3.2);
      engine.tick(const Duration(milliseconds: 16));
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec);
      canvas.drawColor(const Color(0xFF000000), BlendMode.src);
      engine.paint(canvas, const Size(w, h));
      final image = (await tester.runAsync(() => rec.endRecording().toImage(w.round(), h.round())))!;
      final vis = engine.debugGroupVis(con.g.id);
      engine.dispose();
      return (image, vis);
    }

    // カメラの向き f = -normal なら表から、f = normal なら裏から見る
    final (_, front) = await render(con.normal * -1);
    final (back, fromBack) = await render(con.normal);
    expect(front, greaterThan(0.99));
    expect(fromBack, greaterThan(0.99), reason: 'the constellation should be drawn from the back as well');

    final out = Directory('../tools/galaxy_space/compare/out');
    if (out.existsSync()) {
      final png = await tester.runAsync(() => back.toByteData(format: ui.ImageByteFormat.png));
      File('${out.path}/flutter_constellation_back.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  });
}
