// lib/core/galaxy_space/nebula_masks.dart
//
// 星雲のモヤの絵(Web の webapp/src/lib/space/nebulaSprites.ts と同じ式)。円形のぼかしではなく、
// ちぎれた筋のあるモヤ(明るいガス)と、細い暗い筋(暗黒帯)。ノイズ(フラクタルノイズ)から作る。
// Flutter では、全部を1枚の「アトラス」画像にまとめておき、drawAtlas で1回に描く(星雲の描画を軽くするため)。
// アトラスの作成は少し重いので、別スレッド(compute)で呼ぶ。ここは dart:ui を使わない純粋な計算にしてある。
// 一致は golden.json の nebulaMask で確かめる。

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:lefture/core/galaxy_space/nebula_cloud.dart' show nebulaShapes;
import 'package:lefture/core/galaxy_space/star_random.dart';

/// モヤの絵の高さ(px)。
const int nebulaMaskSize = 112;

/// 絵の横の伸び(Web は drawImage で横に引き伸ばす。ここでは最初から伸ばした形で作る)
const double nebulaGasAspect = 1.45;
const double nebulaDustAspect = 2.4;

final int _gasW = (nebulaMaskSize * nebulaGasAspect).round();
final int _dustW = (nebulaMaskSize * nebulaDustAspect).round();

/// アトラス画像の大きさ。1行目に明るいガス、2行目に暗黒帯を並べる。
int get nebulaAtlasWidth => math.max(nebulaShapes * _gasW, nebulaShapes * _dustW);
int get nebulaAtlasHeight => nebulaMaskSize * 2;

/// shape(0〜5)の絵が、アトラスのどこにあるか。[左, 上, 右, 下]
List<double> nebulaCell(int shape, {required bool dust}) {
  final w = dust ? _dustW : _gasW;
  final top = dust ? nebulaMaskSize : 0;
  return [(shape * w).toDouble(), top.toDouble(), ((shape + 1) * w).toDouble(), (top + nebulaMaskSize).toDouble()];
}

double _clamp(double x, double a, double b) => x < a ? a : (x > b ? b : x);

double _smooth(double a, double b, double x) {
  final t = _clamp((x - a) / (b - a), 0, 1);
  return t * t * (3 - 2 * t);
}

double _hash2(int ix, int iy, int s) {
  var h = i32(imul(ix, 374761393) + imul(iy, 668265263) + imul(s, 2147483647));
  h = imul(h ^ (u32(h) >> 13), 1274126177);
  return u32(h ^ (u32(h) >> 16)) / 4294967296;
}

double _vnoise(double x, double y, int s) {
  final ix = x.floor();
  final iy = y.floor();
  final fx = x - ix;
  final fy = y - iy;
  final u = fx * fx * (3 - 2 * fx);
  final v = fy * fy * (3 - 2 * fy);
  final a = _hash2(ix, iy, s);
  final b = _hash2(ix + 1, iy, s);
  final c = _hash2(ix, iy + 1, s);
  final d = _hash2(ix + 1, iy + 1, s);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}

double _fbm(double x, double y, int s) {
  var a = 0.5;
  var f = 1.0;
  var t = 0.0;
  for (var i = 0; i < 5; i++) {
    t += a * _vnoise(x * f, y * f, s + i);
    f *= 2.03;
    a *= 0.5;
  }
  return t;
}

/// モヤの絵の、(u, v)(どちらも -1〜1、円の中心が 0)での濃さ(0〜1)。
double nebulaMaskAt(int shape, bool dust, double u, double v) {
  final r = math.sqrt(u * u + v * v);
  if (r >= 1) return 0;
  final base = math.pow(1 - r, dust ? 1.0 : 1.35).toDouble();
  final wx = _fbm(u * 1.8 + 3.1, v * 1.8 - 1.7, shape * 5) - 0.5;
  final wy = _fbm(u * 1.8 - 2.3, v * 1.8 + 4.4, shape * 5 + 2) - 0.5;
  final n = _fbm(u * 2.7 + wx * 2.2, v * 2.7 + wy * 2.2, shape * 5 + 11);
  final ridge = 1 - (2 * n - 1).abs();
  return _clamp(dust ? base * _smooth(0.58, 1.0, ridge) : base * (0.2 + 1.15 * ridge * ridge), 0, 1);
}

/// アトラスの画素(RGBA8888、白に濃さのアルファ。色はあとで ColorFilter / drawAtlas の色で付ける)。
class NebulaAtlasPixels {
  const NebulaAtlasPixels(this.pixels, this.width, this.height);
  final Uint8List pixels;
  final int width;
  final int height;
}

/// 全部の絵を作る(別スレッドで呼ぶ想定。引数は compute の形に合わせた飾り)。
NebulaAtlasPixels buildNebulaAtlasPixels([Object? _]) {
  final w = nebulaAtlasWidth;
  final h = nebulaAtlasHeight;
  final px = Uint8List(w * h * 4);
  for (var shape = 0; shape < nebulaShapes; shape++) {
    for (final dust in const [false, true]) {
      final cell = nebulaCell(shape, dust: dust);
      final x0 = cell[0].toInt();
      final y0 = cell[1].toInt();
      final cw = (cell[2] - cell[0]).toInt();
      for (var py = 0; py < nebulaMaskSize; py++) {
        for (var cx = 0; cx < cw; cx++) {
          final m = nebulaMaskAt(shape, dust, (cx / (cw - 1)) * 2 - 1, (py / (nebulaMaskSize - 1)) * 2 - 1);
          // 濃さを、白のプレマルチ(RGB も同じ値)で
          final v = (m * 255).round();
          final o = ((y0 + py) * w + x0 + cx) * 4;
          px[o] = v;
          px[o + 1] = v;
          px[o + 2] = v;
          px[o + 3] = v;
        }
      }
    }
  }
  return NebulaAtlasPixels(px, w, h);
}
