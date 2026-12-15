// lib/presentation/widgets/galaxy_space/constellation_art.dart
//
// 星座の絵(1000×1000、y 下向きの SVG の path)を描く。Web の spaceEngine.ts の artPaths / paintArt / drawConstellationThumb と同じ。
// 図鑑・詳細カードの小さな絵と、星空の中の絵(F6)で使う。

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';
import 'package:path_parsing/path_parsing.dart';

/// 太さごとにまとめた星座の絵
class ArtPaths {
  ArtPaths._(this.bold, this.medium, this.thin, this.dash, this.fill, this.dots);
  final Path bold, medium, thin, dash, fill;
  final List<ConstellationDot> dots;
  final Map<int, Path> _dashed = {};

  List<List<Offset>>? _polylines;

  /// 絵の線を細かい折れ線にしたもの(絵の単位で 15 ごと)。名札が絵に被らないように避けるのに使う
  List<List<Offset>> get polylines => _polylines ??= [
        for (final path in [bold, medium, thin, dash])
          for (final m in path.computeMetrics())
            [
              for (var d = 0.0; d < m.length; d += 15) m.getTangentForOffset(d)!.position,
              m.getTangentForOffset(m.length)!.position,
            ],
      ];

  /// 破線にした dash(星空で毎フレーム描くので、刻みの長さを対数で丸めて使い回す)
  Path dashedBy(double on) {
    final key = (math.log(on) * 12).round();
    return _dashed.putIfAbsent(key, () {
      if (_dashed.length > 24) _dashed.clear();
      final d = math.exp(key / 12);
      return dashed(dash, d, d);
    });
  }

  static final Map<ConstellationArt, ArtPaths> _cache = {};

  /// 絵を Path にする(読めない path は飛ばす)。同じ絵は使い回す
  static ArtPaths? of(ConstellationArt? art) {
    if (art == null) return null;
    final hit = _cache[art];
    if (hit != null) return hit;
    final out = ArtPaths._(Path(), Path(), Path(), Path(), Path(), art.dots);
    for (final a in art.strokes) {
      final path = Path();
      try {
        writeSvgPathDataToPath(a.d, _PathProxy(path));
      } catch (_) {
        continue;
      }
      final target = a.dash ? out.dash : (a.w == 'bold' ? out.bold : (a.w == 'thin' ? out.thin : out.medium));
      target.addPath(path, Offset.zero);
      if (a.fill) out.fill.addPath(path, Offset.zero);
    }
    if (_cache.length > 64) _cache.clear();
    _cache[art] = out;
    return out;
  }
}

class _PathProxy implements PathProxy {
  _PathProxy(this.p);
  final Path p;
  @override
  void moveTo(double x, double y) => p.moveTo(x, y);
  @override
  void lineTo(double x, double y) => p.lineTo(x, y);
  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) => p.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void close() => p.close();
}

/// 破線にする(on / off の長さで切り出す)
Path dashed(Path src, double on, double off) {
  final out = Path();
  for (final m in src.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      out.addPath(m.extractPath(d, d + on), Offset.zero);
      d += on + off;
    }
  }
  return out;
}

Color _c(int r, int g, int b, double a) => Color.fromRGBO(r, g, b, a.clamp(0.0, 1.0));

/// 星座の絵を描く(太さごとに淡く)。w: 画面の px を絵の単位に直す
void paintArt(Canvas canvas, ArtPaths art, double a, double Function(double) w) {
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  canvas.drawPath(art.fill, Paint()..color = _c(150, 195, 255, 0.06 * a));
  canvas.drawPath(art.bold, stroke
    ..color = _c(150, 195, 255, 0.09 * a)
    ..strokeWidth = w(6));
  canvas.drawPath(art.bold, stroke
    ..color = _c(185, 215, 255, 0.42 * a)
    ..strokeWidth = w(1.4));
  canvas.drawPath(art.medium, stroke
    ..color = _c(185, 215, 255, 0.3 * a)
    ..strokeWidth = w(1.0));
  canvas.drawPath(art.thin, stroke
    ..color = _c(185, 215, 255, 0.18 * a)
    ..strokeWidth = w(0.7));
  canvas.drawPath(art.dashedBy(w(4)), stroke
    ..strokeCap = StrokeCap.butt
    ..color = _c(185, 215, 255, 0.25 * a)
    ..strokeWidth = w(0.9));
  final dot = Paint()..color = _c(185, 215, 255, 0.35 * a);
  for (final d in art.dots) {
    final r = d.r ?? 2;
    canvas.drawCircle(Offset(d.x, d.y), r > w(1) ? r : w(1), dot);
  }
}

/// 図鑑・詳細カード用: 星座の絵と星と線(size × size の論理ピクセル)
class ConstellationThumbPainter extends CustomPainter {
  const ConstellationThumbPainter(this.group);
  final GalaxyGroup group;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 1000;
    canvas.save();
    canvas.scale(k);
    final art = ArtPaths.of(group.art);
    if (art != null) paintArt(canvas, art, 1.6, (v) => v / k);
    final pts = {for (final p in group.layout?.points ?? const <ConstellationPoint>[]) p.starId: p};
    final lines = Path();
    for (final l in group.layout?.lines ?? const <ConstellationLine>[]) {
      final a = pts[l.a], b = pts[l.b];
      if (a == null || b == null) continue;
      lines
        ..moveTo(a.x, a.y)
        ..lineTo(b.x, b.y);
    }
    canvas.drawPath(
      lines,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..color = const Color.fromRGBO(235, 245, 255, 0.85)
        ..strokeWidth = 1.6 / k,
    );
    String? core;
    for (final m in group.members) {
      if (m.role == GalaxyMemberRole.core) core = m.starId;
    }
    for (final p in pts.values) {
      final big = p.starId == core;
      canvas.drawCircle(
        Offset(p.x, p.y),
        (big ? 4 : 3) / k,
        Paint()..color = big ? const Color.fromRGBO(255, 214, 120, 1) : const Color.fromRGBO(255, 255, 255, 0.95),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ConstellationThumbPainter old) => old.group != group;
}

/// 星座の小さな絵の背景(Web の .space-con-thumb)
const Color constellationThumbBackground = Color.fromRGBO(20, 28, 70, 0.55);
