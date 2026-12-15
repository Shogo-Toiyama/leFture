// lib/core/galaxy_space/nebula_cloud.dart
//
// 星空の中の星雲の「描くモヤ」と「暗黒帯」(Web の webapp/src/lib/space/nebulaCloud.ts と同じ。値は一致させる)。
// レイアウトが決めたモヤ(space_layout.dart の puffs: 中心のまわりに丸く散らした大きな円)をそのまま描くと球に見えるので、
// 描画のときだけ雲らしく作り直す。
//   1. 星雲ごとに決まった向きへ引き伸ばして、細長くちぎれた形にする
//   2. 大きなモヤ1つを、広い霞(うすい)と、小さな濃いかたまり数個に分ける(濃淡のムラと縁のちぎれ)
//   3. 長い向きに沿って、少し曲がりながら横切る暗い筋(暗黒帯)を置く
// puffs 自体は Web と値を合わせる対象なので変えず、結果は別に持つ。形は星雲のIDで決まる。
// 乱数を引く順番まで Web と同じにしてある(変えると形がずれる)。一致は golden.json の nebula / nebulaWide で確かめる。

import 'dart:math' as math;

import 'package:lefture/core/galaxy_space/space_layout.dart';
import 'package:lefture/core/galaxy_space/star_forge.dart';
import 'package:lefture/core/galaxy_space/star_random.dart';

class NebulaLobe {
  const NebulaLobe({required this.pos, required this.rad, required this.col, required this.a, required this.t, required this.jit, required this.sp});
  final V3 pos;
  final double rad;
  final Rgb col;
  final double a;

  /// 中心からの距離(星雲の広がりを1としたもの)。中心ほどモヤが重なるので、そこを弱くするのに使う
  final double t;

  /// 引き伸ばした向きからのずれ(ラジアン)
  final double jit;

  /// モヤの絵(0〜5)
  final int sp;
}

class NebulaLane {
  const NebulaLane({required this.pos, required this.rad, required this.a, required this.sp});
  final V3 pos;
  final double rad;
  final double a;
  final int sp;
}

class NebulaCloud {
  const NebulaCloud(this.lobes, this.lanes, this.axis);
  final List<NebulaLobe> lobes;
  final List<NebulaLane> lanes;

  /// 星雲の長い向き(単位ベクトル)
  final V3 axis;
}

const double _stretch = 1.75;
const double _squeeze = 0.7;
const int _subLobes = 6;

/// モヤの絵の数(nebula_masks.dart と同じ)
const int nebulaShapes = 6;

/// 星雲の広がり(spread=1のとき)。t を 0〜1 付近にそろえる
const double _extent = 17;
const int _laneCount = 3;
const int _laneSteps = 7;
const List<double> _warm = [255, 238, 214];
const List<double> _cool = [170, 200, 255];

NebulaCloud buildNebulaCloud(String id, V3 center, List<NebulaPuff> puffs, double spread) {
  final r = mulberry32(hashStr('nebula-cloud:$id'));
  const tau = math.pi * 2;
  // 引き伸ばす向き: 水平寄りの、ランダムな向き
  final th = r() * tau;
  final tilt = (r() - 0.5) * 0.9;
  final axis = V3(math.cos(th), tilt, math.sin(th)).normalized();
  final ext = _extent * spread;

  final lobes = <NebulaLobe>[];
  for (final p in puffs) {
    final d = p.pos - center;
    final along = d.dot(axis);
    final par = axis * along;
    final perp = d - par;
    final base = center + (par * _stretch + perp * _squeeze);
    double tOf(V3 q) => (q - center).length / ext;
    // 霞: 元の大きさで、うすく(引数の評価順は Web と同じ: jit の乱数が先、sp が後)
    final jit0 = gauss(r) * 0.5;
    final sp0 = (r() * nebulaShapes).floor();
    lobes.add(NebulaLobe(pos: base, rad: p.rad, col: p.col, a: p.a * 0.9, t: tOf(base), jit: jit0, sp: sp0));
    // 小さな濃いかたまり: 霞の中の、少し色のずれた塊
    for (var j = 0; j < _subLobes; j++) {
      final dx = r() - 0.5;
      final dy = (r() - 0.5) * 0.7;
      final dz = r() - 0.5;
      final dir = V3(dx, dy, dz).normalized();
      final off = p.rad * (0.1 + 0.6 * r());
      final warmCool = r() < 0.5 ? _warm : _cool;
      final col = mix(p.col, warmCool, 0.12 + 0.3 * r());
      final pos = base + dir * off;
      final rad = p.rad * (0.28 + 0.35 * r());
      final a = p.a * (0.5 + 0.9 * r());
      final jit = gauss(r) * 0.5;
      final sp = (r() * nebulaShapes).floor();
      lobes.add(NebulaLobe(pos: pos, rad: rad, col: col, a: a, t: tOf(pos), jit: jit, sp: sp));
    }
  }

  // 暗黒帯: 長い向きに沿って、少し曲がりながら横切る
  final side = axis.cross(const V3(0, 1, 0)).normalized();
  final lanes = <NebulaLane>[];
  for (var l = 0; l < _laneCount; l++) {
    final off = ((l - (_laneCount - 1) / 2) * 5.5 + (r() - 0.5) * 2.5) * spread;
    final ph = r() * tau;
    final amp = (2 + r() * 3) * spread;
    for (var k = 0; k < _laneSteps; k++) {
      final s = (k / (_laneSteps - 1)) * 2 - 1;
      final along = s * (15 + r() * 3) * spread;
      final bend = math.sin(s * 2.4 + ph) * amp + off;
      final jy = (r() - 0.5) * 2.5 * spread;
      final pos = center + axis * along + (side * bend + V3(0, jy, 0));
      final rad = (3.4 + r() * 2.6) * spread;
      final a = 0.2 + r() * 0.16;
      final sp = (r() * nebulaShapes).floor();
      lanes.add(NebulaLane(pos: pos, rad: rad, a: a, sp: sp));
    }
  }
  return NebulaCloud(lobes, lanes, axis);
}
