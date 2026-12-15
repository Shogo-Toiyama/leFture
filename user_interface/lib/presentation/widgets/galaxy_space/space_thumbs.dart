// lib/presentation/widgets/galaxy_space/space_thumbs.dart
//
// 図鑑と詳細カードの小さな絵(Web の spaceEngine.ts の drawThumb / drawDetailStar、SpaceView.tsx の nebulaSwatch と同じ)。

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:lefture/core/galaxy_space/star_forge.dart';
import 'package:lefture/core/galaxy_space/star_look.dart';
import 'package:lefture/core/galaxy_space/star_random.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_engine.dart';
import 'package:lefture/presentation/widgets/galaxy_space/star_painter.dart';

Color _rgb(Rgb c, double a) => Color.fromRGBO(c[0].toInt().clamp(0, 255), c[1].toInt().clamp(0, 255), c[2].toInt().clamp(0, 255), a.clamp(0.0, 1.0));

/// 図鑑の行の小さな星(30px): 光の玉と、子の数だけの点
class StarThumb extends StatelessWidget {
  const StarThumb({super.key, required this.look});
  final StarLook? look;

  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: 30, child: CustomPaint(painter: _StarThumbPainter(look)));
}

class _StarThumbPainter extends CustomPainter {
  const _StarThumbPainter(this.look);
  final StarLook? look;

  @override
  void paint(Canvas canvas, Size size) {
    final l = look;
    if (l == null) return;
    canvas.drawImageRect(
      glowSprite(l.base),
      const Rect.fromLTWH(0, 0, 64, 64),
      const Rect.fromLTWH(3, 3, 24, 24),
      Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.low,
    );
    final n = l.comps.length;
    for (var i = 0; i < n; i++) {
      final c = l.comps[i];
      final a = (i / math.max(1, n)) * math.pi * 2 - 1.2;
      canvas.drawCircle(Offset(15 + math.cos(a) * 11, 15 + math.sin(a) * 6), 1.3 * c.size, Paint()..color = _rgb(c.col, 0.9));
    }
  }

  @override
  bool shouldRepaint(_StarThumbPainter old) => old.look != look;
}

/// 詳細カードの星(84px)。工房と同じ描き方で、星空と同じ時刻で動く
class DetailStar extends StatelessWidget {
  const DetailStar({super.key, required this.engine, required this.look});
  final SpaceEngine engine;
  final StarLook look;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox.square(dimension: 84, child: CustomPaint(painter: _DetailStarPainter(engine, look))),
    );
  }
}

class _DetailStarPainter extends CustomPainter {
  _DetailStarPainter(this.engine, this.look) : super(repaint: engine);
  final SpaceEngine engine;
  final StarLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final t = engine.time;
    final p = {...look.p, 'size': math.min(look.p['size']!, 1.1)};
    final c = Offset(s / 2, s / 2);
    drawStar(canvas, c, s, p, look.seed, t, opaque: true);
    canvas.saveLayer(Offset.zero & size, Paint()..blendMode = BlendMode.plus);
    drawCompanions(canvas, c.dx, c.dy, s * 0.075 * p['size']!, look, t, 1, 0.9);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DetailStarPainter old) => old.look != look || old.engine != engine;
}

/// 星雲のサムネイル: メンバーの星(最初の4つ)の色を重ねた雲(球ではなく、ちぎれたモヤ)。
/// Web の webapp/src/lib/space/nebulaThumb.ts と同じ(乱数を引く順番まで同じ)。
class NebulaSwatch extends StatelessWidget {
  const NebulaSwatch({super.key, required this.group, required this.engine, this.size = 44});
  final GalaxyGroup group;
  final SpaceEngine engine;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cols = <Rgb>[
      for (final m in group.members.take(4))
        if (engine.lookOf(m.starId) case final look?) look.base,
    ];
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: NebulaThumbPainter(seedKey: group.id, cols: cols)),
    );
  }
}

class NebulaThumbPainter extends CustomPainter {
  NebulaThumbPainter({required this.seedKey, required this.cols});
  final String seedKey;
  final List<Rgb> cols;

  static const _tau = math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(10)));
    canvas.drawRect(rect, Paint()..color = const Color.fromRGBO(10, 14, 38, 0.85));

    final rnd = mulberry32(hashStr('nebula-thumb:$seedKey'));
    final base = cols.isEmpty ? <Rgb>[const [150, 170, 255]] : cols;
    // 色は2〜4色: 星の色 + ずらした色(同じ色だけだと平らに見える)
    final palette = <Rgb>[];
    for (var i = 0; i < 4; i++) {
      final c = base[i % base.length];
      final shift = i < base.length ? 0.0 : 38.0;
      palette.add([
        for (var k = 0; k < 3; k++) math.max(0.0, math.min(255.0, c[k] + (rnd() - 0.5) * 2 * shift + (k == 2 ? shift * 0.4 : 0))),
      ]);
    }

    final rot = rnd() * math.pi;
    final cs = math.cos(rot);
    final sn = math.sin(rot);
    final rx = 0.34 * s;
    final ry = 0.19 * s;

    // 雲だけを別の層に描いて(足し算で重ねる)、背景の上に通常の重ねで載せる(Web は透明なキャンバスに描いて背景の上に重ねる)
    canvas.saveLayer(rect, Paint());
    final puff = Paint()..blendMode = BlendMode.plus;
    void drawPuff(double x, double y, double rad, Rgb col, double a, List<double> stops, List<double> alphas) {
      final c = Offset(x, y);
      puff.shader = ui.Gradient.radial(c, rad, [for (final k in alphas) _rgb(col, a * k)], stops);
      canvas.drawCircle(c, rad, puff);
    }

    for (var i = 0; i < 22; i++) {
      // 楕円の中、中心寄りに多く
      final ang = rnd() * _tau;
      final rr = math.sqrt(rnd()) * (0.55 + 0.45 * rnd());
      final lx = math.cos(ang) * rr * rx;
      final ly = math.sin(ang) * rr * ry;
      final x = s / 2 + lx * cs - ly * sn;
      final y = s / 2 + lx * sn + ly * cs;
      final rad = s * (0.09 + rnd() * 0.13);
      final a = 0.07 + rnd() * 0.12;
      final col = palette[(rnd() * palette.length).floor()];
      drawPuff(x, y, rad, col, a, const [0, 0.45, 1], const [1, 0.4, 0]);
    }
    // 細かいモヤ(ちぎれた縁・ムラ): 小さく、少し外側にも散らす
    for (var i = 0; i < 14; i++) {
      final ang = rnd() * _tau;
      final rr = 0.4 + rnd() * 0.75;
      final lx = math.cos(ang) * rr * rx;
      final ly = math.sin(ang) * rr * ry;
      final x = s / 2 + lx * cs - ly * sn;
      final y = s / 2 + lx * sn + ly * cs;
      final rad = s * (0.04 + rnd() * 0.06);
      final col = palette[(rnd() * palette.length).floor()];
      drawPuff(x, y, rad, col, 0.2, const [0, 1], const [1, 0]);
    }
    canvas.restore();

    // まわりの小さな星(数個だけ。雲の外にも星があるように)
    final star = Paint();
    for (var i = 0; i < 9; i++) {
      final x = rnd() * s;
      final y = rnd() * s;
      final big = rnd() < 0.25;
      star.color = Color.fromRGBO(235, 242, 255, big ? 0.9 : 0.45 + rnd() * 0.3);
      canvas.drawCircle(Offset(x, y), big ? 1.1 : 0.7, star);
    }
  }

  @override
  bool shouldRepaint(NebulaThumbPainter old) => old.seedKey != seedKey || old.cols.length != cols.length || !_sameCols(old.cols, cols);

  static bool _sameCols(List<Rgb> a, List<Rgb> b) {
    for (var i = 0; i < a.length; i++) {
      for (var k = 0; k < 3; k++) {
        if (a[i][k] != b[i][k]) return false;
      }
    }
    return true;
  }
}
