// lib/presentation/widgets/galaxy_space/star_painter.dart
//
// 工房の星の描き方(Web の webapp/src/lib/space/starForgeCore.js の drawStar を移したもの。計画 07 の 5、F3)。
// 星空で近い星を描くのに使う。背景は描かない(Web の drawStar.transparent = true と同じ)。
//
// Web との違い:
// - 伴星(p.comp)は描かない。星空では伴星を子ごとの色で SpaceEngine が描くので、p.comp はいつも 0(Web の lookFor と同じ)。
// - 表面の模様と光条の画像は、作るのに非同期の変換が要る。できるまでの数フレームは模様・光条なしで描く。

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:lefture/core/galaxy_space/star_forge.dart';
import 'package:lefture/core/galaxy_space/star_look.dart';
import 'package:lefture/core/galaxy_space/star_random.dart';

const double _tau = math.pi * 2;
const double _deg = math.pi / 180;
const Rgb _white = [255, 255, 255];
const Rgb _black = [0, 0, 0];
const Rgb _sky = [8, 10, 22];

/// Web の rgba() と同じ(色は切り捨て、透明度は 0..1 に収める)
Color _rgba(Rgb c, double a) => Color.fromRGBO(
      c[0].toInt().clamp(0, 255),
      c[1].toInt().clamp(0, 255),
      c[2].toInt().clamp(0, 255),
      clamp01(a),
    );

double _vnoise(double x, double y, int s) {
  final xi = x.floor(), yi = y.floor();
  final xf = x - xi, yf = y - yi;
  final u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
  final a = h2(xi, yi, s), b = h2(xi + 1, yi, s), c = h2(xi, yi + 1, s), d = h2(xi + 1, yi + 1, s);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}

double _coronaNoise(double a, double t, int seed) {
  final r = rngFor(seed, 7);
  var s = 0.0, tot = 0.0;
  const f = [3, 5, 8, 13, 21];
  for (var k = 0; k < f.length; k++) {
    final amp = 1 / (k + 1);
    s += amp * math.sin(f[k] * a + r() * _tau + t * (0.6 + r() * 1.4));
    tot += amp;
  }
  return 0.5 + 0.5 * s / tot;
}

/// 同心円の radial gradient(内側の円 r0 から外側の円 r1 まで。内側は最初の色)。
/// Canvas 2D の createRadialGradient(c, r0, c, r1) と同じ。Flutter の focalRadius は中心が原点だと使えないので、止まり位置を直して普通の円にする。
ui.Gradient ringGradient(Offset c, double r0, double r1, List<Color> colors, [List<double>? stops]) {
  final st = stops ?? [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)];
  final k = r1 <= 0 ? 0.0 : clamp01(r0 / r1);
  return ui.Gradient.radial(c, r1, [colors.first, ...colors], [0, for (final x in st) k + x * (1 - k)]);
}

Rgb _ringColor(double tone, Rgb base) {
  const stops = [
    (0.0, <double>[195, 130, 85]),
    (0.35, <double>[225, 195, 145]),
    (0.65, <double>[215, 230, 248]),
    (1.0, <double>[155, 195, 255]),
  ];
  Rgb pal = stops[0].$2;
  for (var i = 0; i < stops.length - 1; i++) {
    final (t0, c0) = stops[i];
    final (t1, c1) = stops[i + 1];
    if (tone <= t1) {
      pal = mix(c0, c1, clamp01((tone - t0) / (t1 - t0)));
      break;
    }
  }
  return mix(pal, base, 0.35);
}

/// 画素から作る画像(表面の模様・光条)。変換は非同期なので、できるまでは null を返す。
class _PixelImages {
  _PixelImages(this.limit);
  final int limit;
  final Map<String, ui.Image> _ready = {};
  final Set<String> _pending = {};

  ui.Image? get(String key, int w, int h, Uint8List Function() pixels) {
    final img = _ready[key];
    if (img != null) return img;
    if (_pending.add(key)) {
      ui.decodeImageFromPixels(pixels(), w, h, ui.PixelFormat.rgba8888, (image) {
        _pending.remove(key);
        if (_ready.length > limit) {
          for (final old in _ready.values) {
            old.dispose();
          }
          _ready.clear();
        }
        _ready[key] = image;
      });
    }
    return null;
  }

  /// 作りかけがあるか(テストで、そろうまで待つのに使う)
  bool get busy => _pending.isNotEmpty;
}

final _tex = _PixelImages(80);
final _spikes = _PixelImages(60);

/// 表面の模様・光条の画像を作っている途中か
bool get starImagesBusy => _tex.busy || _spikes.busy;

/// 表面の模様(粒状斑と小さな黒点)。星の色に合わせる。128×128
ui.Image? _surfaceTex(int seed, StarParams p, Rgb base) {
  final key = '$seed|${(p['temp']! / 200).round()}|${p['granScale']!.toStringAsFixed(1)}|${p['gran']!.toStringAsFixed(2)}|${p['spots']!.toStringAsFixed(2)}';
  return _tex.get(key, 128, 128, () {
    const n = 128;
    final data = Uint8List(n * n * 4);
    final r = rngFor(seed, 5);
    final ns = (p['spots']! * 9).round();
    final spots = [for (var i = 0; i < ns; i++) (x: 0.22 + r() * 0.56, y: 0.22 + r() * 0.56, r: 0.012 + r() * 0.025)];
    final hot = mix(base, _white, 0.42);
    final dark = <double>[base[0] * 0.34, base[1] * 0.24, base[2] * 0.3];
    final spotCol = <double>[base[0] * 0.1, base[1] * 0.06, base[2] * 0.12];
    final gran = p['gran']!, granScale = p['granScale']!, spotK = p['spots']!;
    for (var j = 0; j < n; j++) {
      for (var i = 0; i < n; i++) {
        final u = i / n, v = j / n;
        var nz = 0.0, amp = 0.55, f = granScale;
        for (var o = 0; o < 3; o++) {
          nz += amp * _vnoise(u * f, v * f, seed + o * 97);
          amp *= 0.5;
          f *= 2.1;
        }
        nz = clamp01(nz / 0.9625);
        final cell = (nz - 0.5) * 2 * gran;
        var col = cell >= 0 ? mix(base, hot, clamp01(cell * 0.85)) : mix(base, dark, clamp01(-cell * 0.9));
        for (final s in spots) {
          final d = math.sqrt((u - s.x) * (u - s.x) + (v - s.y) * (v - s.y)) / s.r;
          if (d < 1.8) {
            final umbra = d < 0.8 ? 1.0 : clamp01((1.8 - d) / 1.0) * 0.45;
            col = mix(col, spotCol, spotK * umbra * 0.92);
          }
        }
        final k = (j * n + i) * 4;
        data[k] = col[0].toInt().clamp(0, 255);
        data[k + 1] = col[1].toInt().clamp(0, 255);
        data[k + 2] = col[2].toInt().clamp(0, 255);
        data[k + 3] = 255;
      }
    }
    return data;
  });
}

/// 光条1本の画像(根元が明るく、先へ細く消える)。192×48
ui.Image? _spikeTex(double temp, Rgb base) {
  final key = '${(temp / 200).round()}';
  return _spikes.get(key, 192, 48, () {
    const w = 192, h = 48;
    final data = Uint8List(w * h * 4);
    final core = mix(base, _white, 0.72);
    for (var j = 0; j < h; j++) {
      final v = (j + 0.5 - h / 2) / (h / 2);
      final v2 = v * v;
      for (var i = 0; i < w; i++) {
        final u = i / (w - 1);
        final fadeIn = u < 0.12 ? 0.55 + 0.45 * (u / 0.12) : 1.0;
        final along = fadeIn * math.pow(1 - u, 2.3);
        final sOuter = 0.28 * (1 - 0.65 * u) + 0.05;
        final sCore = 0.085 * (1 - 0.7 * u) + 0.015;
        final gOuter = math.exp(-v2 / (2 * sOuter * sOuter));
        final gCore = math.exp(-v2 / (2 * sCore * sCore));
        final a = clamp01(along * (gOuter * 0.52 + gCore * 0.78));
        final col = mix(base, core, clamp01(gCore * 0.85));
        final k = (j * w + i) * 4;
        // Flutter の rgba8888 は「色に透明度を掛けた値」(premultiplied)で読まれるので、ここで掛けておく
        final ai = (a * 255).toInt();
        data[k] = col[0].toInt().clamp(0, 255) * ai ~/ 255;
        data[k + 1] = col[1].toInt().clamp(0, 255) * ai ~/ 255;
        data[k + 2] = col[2].toInt().clamp(0, 255) * ai ~/ 255;
        data[k + 3] = ai;
      }
    }
    return data;
  });
}

void _drawCorona(Canvas canvas, double r, StarParams p, Rgb base, int seed, double t, double b) {
  final corona = p['corona']!;
  if (corona <= 0.001) return;
  const r0 = 22.0, size = 128.0;
  final coronaLen = p['coronaLen']!, coronaSpeed = p['coronaSpeed']!;
  // Web と同じく 128px の画像(中心 64、星の半径 22)に描いてから、半径 R の大きさへ拡大する(拡大でぼけて柔らかくなる)
  final rec = ui.PictureRecorder();
  final target = canvas;
  canvas = Canvas(rec);
  canvas.translate(size / 2, size / 2);
  final paint = Paint()..blendMode = BlendMode.plus;
  final maxR = r0 * (1 + coronaLen * 1.15);
  for (var l = 0; l < 3; l++) {
    const pts = 72;
    final path = Path();
    for (var i = 0; i <= pts; i++) {
      final a = i / pts * _tau;
      final f = _coronaNoise(a, t * coronaSpeed, seed + l * 17);
      final rr = r0 * (1 + coronaLen * (0.15 + 0.85 * f) * (0.55 + l * 0.22));
      final x = math.cos(a) * rr, y = math.sin(a) * rr;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    final col = mix(base, _white, l == 0 ? 0.3 : 0.1);
    paint.shader = ringGradient(
      Offset.zero,
      r0 * 0.85,
      maxR,
      [_rgba(col, corona * (0.34 - l * 0.08) * b), _rgba(base, corona * (0.14 - l * 0.03) * b), _rgba(base, 0)],
      const [0, 0.45, 1],
    );
    canvas.drawPath(path, paint);
  }
  // 放射状の淡い筋
  final sr = rngFor(seed, 11);
  for (var i = 0; i < 10; i++) {
    final ang = sr() * _tau + math.sin(t * coronaSpeed * 0.4 + i) * 0.08;
    final len = r0 * (1.1 + coronaLen * (0.45 + sr() * 0.7));
    canvas.save();
    canvas.rotate(ang);
    paint.shader = ui.Gradient.radial(
      Offset(len * 0.65, 0),
      len * 0.55,
      [_rgba(mix(base, _white, 0.25), corona * 0.22 * b), _rgba(base, 0)],
      null,
      TileMode.clamp,
      null,
      const Offset(r0 * 0.9, 0),
      0,
    );
    final ry = r0 * (0.18 + sr() * 0.18);
    canvas.drawOval(Rect.fromCenter(center: Offset(len * 0.6, 0), width: len * 0.9, height: ry * 2), paint);
    canvas.restore();
  }
  final pic = rec.endRecording();
  final img = pic.toImageSync(size.toInt(), size.toInt());
  pic.dispose();
  final drawS = size * r / r0;
  target.drawImageRect(
    img,
    const Rect.fromLTWH(0, 0, size, size),
    Rect.fromCenter(center: Offset.zero, width: drawS, height: drawS),
    Paint()
      ..blendMode = BlendMode.plus
      ..filterQuality = FilterQuality.low,
  );
  img.dispose();
}

void _drawRing(Canvas canvas, double r, StarParams p, Rgb base, int seed, bool front, double b) {
  final ring = p['ring']!;
  if (ring <= 0.001) return;
  final tilt = p['ringTilt']! * _deg;
  final colBase = _ringColor(p['ringTone']!, base);
  final rr0 = rngFor(seed, 13);
  final gap1 = 0.25 + rr0() * 0.18, gap2 = 0.65 + rr0() * 0.15;
  const steps = 28;
  final start = front ? 0.0 : math.pi;
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..blendMode = BlendMode.plus
    ..strokeWidth = math.max(0.45, r * p['ringWidth']! * 0.065);
  for (var j = 0; j <= steps; j++) {
    final u = j / steps;
    final f = u - 0.5;
    final rr = r * p['ringSize']! * (1 + f * p['ringWidth']!);
    final gap = math.min((u - gap1).abs(), (u - gap2).abs());
    if (gap < 0.032) continue;
    final edgeFade = 1 - f.abs() * 1.85;
    final density = 0.55 + 0.45 * math.sin(u * 23 + seed);
    final a = ring * 0.34 * edgeFade * density * b * (front ? 1 : 0.72);
    if (a <= 0.003) continue;
    paint.color = _rgba(mix(mix(colBase, base, 0.3), mix(colBase, _black, 0.35), u), a);
    final oval = Rect.fromCenter(center: Offset.zero, width: rr * 2, height: math.max(0.5, rr * math.cos(tilt)) * 2);
    canvas.drawArc(oval, start, math.pi, false, paint);
  }
}

/// 工房と同じ星を、(cx, cy) を中心に描く。S: 工房の画面の大きさ(星の半径は S × 0.075 × size)。t: 秒
/// opaque: 夜空の色と小さなちりも S×S に描く(詳細カードの星。Web の drawStar.transparent = false)
void drawStar(Canvas canvas, Offset center, double s, StarParams p, int seed, double t, {bool opaque = false}) {
  if (opaque) {
    final o = center - Offset(s / 2, s / 2);
    canvas.drawRect(o & Size(s, s), Paint()..color = _rgba(_sky, 1));
    final dust = rngFor(seed, 9);
    final dp = Paint();
    for (var i = 0; i < 40; i++) {
      dp.color = Color.fromRGBO(210, 220, 255, double.parse((0.08 + dust() * 0.35).toStringAsFixed(2)));
      final d = 0.4 + dust() * 1.1;
      canvas.drawRect(Rect.fromLTWH(o.dx + dust() * s, o.dy + dust() * s, d * s / 300, d * s / 300), dp);
    }
  }
  final twinkle = p['twinkle']!, twinkleSpeed = p['twinkleSpeed']!;
  final tw = 1 -
      twinkle * 0.45 * (0.5 + 0.5 * math.sin(t * twinkleSpeed * 2.1 + (seed % 17))) * (0.5 + 0.5 * math.sin(t * twinkleSpeed * 3.3 + (seed % 11)));
  final pr = 1 + p['pulse']! * math.sin(t * p['pulseSpeed']! * 3.0 + (seed % 5));
  final r = s * 0.075 * p['size']! * pr;
  final temp = p['temp']!;
  final base = kelvin(temp);
  final b = p['bright']! * tw;
  final glow = p['glow']!, glowStr = p['glowStr']!, whiteCore = p['whiteCore']!;

  canvas.save();
  canvas.translate(center.dx, center.dy);
  final plus = Paint()..blendMode = BlendMode.plus;

  // 外側の光
  final hr = r * (1.2 + glow * 3);
  plus.shader = ringGradient(
    Offset.zero,
    r * 0.5,
    hr,
    [_rgba(mix(base, _white, temp > 20000 ? 0.25 : 0.1), 0.6 * glowStr * b), _rgba(base, 0.22 * glowStr * b), _rgba(base, 0)],
    const [0, 0.25, 1],
  );
  canvas.drawCircle(Offset.zero, hr, plus);

  // 奥の輪
  canvas.save();
  canvas.rotate(-0.3);
  _drawRing(canvas, r, p, base, seed, false, b);
  canvas.restore();

  // コロナ
  _drawCorona(canvas, r, p, base, seed, t, b);

  // 本体
  // Web と同じく丸いクリップの中で何度も塗る(縁にうっすら明るい線が出るのも Web と同じ)
  canvas.save();
  canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)));
  final big = Rect.fromLTRB(-r * 2, -r * 2, r * 2, r * 2);
  final inner = mix(base, _white, whiteCore);
  final body = Rect.fromLTRB(-r, -r, r, r);
  canvas.drawRect(
    body,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        r,
        [_rgba(inner, 1), _rgba(mix(base, inner, 0.3), 1), _rgba(mix(base, _black, 0.35), 1)],
        const [0, 0.55, 1],
        TileMode.clamp,
        null,
        Offset(-r * 0.15, -r * 0.15),
        0,
      ),
  );
  if (p['gran']! > 0.01 || p['spots']! > 0.01) {
    final tex = _surfaceTex(seed, p, base);
    if (tex != null) {
      canvas.save();
      canvas.rotate(t * p['spin']! * 0.3);
      canvas.drawImageRect(
        tex,
        const Rect.fromLTWH(0, 0, 128, 128),
        Rect.fromLTWH(-r * 1.45, -r * 1.45, r * 2.9, r * 2.9),
        Paint()
          ..color = const Color.fromRGBO(255, 255, 255, 0.82)
          ..filterQuality = FilterQuality.low,
      );
      canvas.restore();
    }
    // 縁を暗く、中心を明るく(模様の上から)
    canvas.drawRect(
      body,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          r,
          [_rgba(inner, whiteCore * 0.55), const Color(0x00000000), _rgba([base[0] * 0.15, base[1] * 0.12, base[2] * 0.18], 0.55)],
          const [0, 0.6, 1],
          TileMode.clamp,
          null,
          Offset(-r * 0.12, -r * 0.12),
          r * 0.2,
        ),
    );
  }
  if (b > 1) {
    canvas.drawRect(big, Paint()
      ..blendMode = BlendMode.plus
      ..color = Color.fromRGBO(255, 255, 255, clamp01((b - 1) * 0.25)));
  } else {
    canvas.drawRect(big, Paint()..color = _rgba(_sky, (1 - b) * 0.6));
  }
  canvas.restore();

  // 手前の輪
  canvas.save();
  canvas.rotate(-0.3);
  _drawRing(canvas, r, p, base, seed, true, b);
  canvas.restore();

  // 光条(手前の柔らかい光の筋と、中心から光条へつながる光)
  var n = p['spikes']!.round();
  if (n == 1) n = 0;
  if (n > 0) {
    final len = r * (1.4 + p['spikeLen']! * 4.2) * (0.85 + 0.15 * tw);
    final halfH = r * 0.22 * p['spikeWidth']!;
    final st = _spikeTex(temp, base);
    if (st != null) {
      final sp = Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(255, 255, 255, clamp01(0.72 * b));
      for (var k = 0; k < n; k++) {
        canvas.save();
        canvas.rotate(p['spikeRot']! * _deg + k * _tau / n);
        canvas.drawImageRect(st, const Rect.fromLTWH(0, 0, 192, 48), Rect.fromLTWH(0, -halfH, len, halfH * 2), sp);
        canvas.restore();
      }
    }
    final bloomR = r * 1.35;
    plus.shader = ui.Gradient.radial(
      Offset.zero,
      bloomR,
      [_rgba(mix(base, _white, 0.78), 0.55 * b), _rgba(mix(base, _white, 0.45), 0.3 * b), _rgba(base, 0.12 * b), _rgba(base, 0)],
      const [0, 0.35, 0.7, 1],
    );
    canvas.drawCircle(Offset.zero, bloomR, plus);
  }
  canvas.restore();
}

final Map<String, ui.Image> _spriteCache = {};

/// 光の玉(64×64)。色は 16 段に丸めて使い回す(Web の glowSprite と同じ)
ui.Image glowSprite(Rgb col) {
  final key = col.map((c) => (c / 16).round()).join(',');
  final hit = _spriteCache[key];
  if (hit != null) return hit;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final shader = ui.Gradient.radial(
    const Offset(32, 32),
    32,
    [const Color.fromRGBO(255, 255, 255, 1), _rgba(mix(col, const [255, 255, 255], 0.6), 0.95), _rgba(col, 0.35), _rgba(col, 0)],
    const [0, 0.12, 0.32, 1],
  );
  c.drawRect(const Rect.fromLTWH(0, 0, 64, 64), Paint()..shader = shader);
  final img = rec.endRecording().toImageSync(64, 64);
  _spriteCache[key] = img;
  return img;
}

/// 伴星(子の星)を、主星のまわりを回る小さな光として描く。r: 主星の画面での半径、t: 秒
void drawCompanions(Canvas canvas, double x, double y, double r, StarLook look, double t, double alpha, [double orbitK = 1]) {
  final paint = Paint()..blendMode = BlendMode.plus;
  for (final c in look.comps) {
    final th = c.ph + t * c.sp;
    final rad = r * c.orbit * orbitK;
    final cx = x + math.cos(th) * rad;
    final cy = y + math.sin(th) * rad * math.cos(c.incl);
    final rr = math.max(0.9, r * 0.32 * c.size);
    paint.shader = ui.Gradient.radial(
      Offset(cx, cy),
      rr * 2.4,
      [_rgba(mix(c.col, const [255, 255, 255], 0.55), 0.95 * alpha), _rgba(c.col, 0.55 * alpha), _rgba(c.col, 0)],
      const [0, 0.3, 1],
    );
    canvas.drawCircle(Offset(cx, cy), rr * 2.4, paint);
  }
}
