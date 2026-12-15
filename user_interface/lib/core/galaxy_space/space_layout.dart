// lib/core/galaxy_space/space_layout.dart
//
// 星空View の「どこに何があるか」(描画のない純粋な計算)。Web の webapp/src/lib/space/spaceLayout.ts と同じ。
// ここを変えたら Web も直し、`node tools/galaxy_space/make_golden.mjs` → test/core/galaxy_space のテストで一致を確かめる。

import 'dart:math' as math;

import 'package:lefture/core/galaxy_space/star_forge.dart';
import 'package:lefture/core/galaxy_space/star_look.dart';
import 'package:lefture/core/galaxy_space/star_random.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';

/// 3次元のベクトル(不変)。
class V3 {
  const V3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;

  static const zero = V3(0, 0, 0);

  V3 operator +(V3 b) => V3(x + b.x, y + b.y, z + b.z);
  V3 operator -(V3 b) => V3(x - b.x, y - b.y, z - b.z);
  V3 operator *(double s) => V3(x * s, y * s, z * s);
  double dot(V3 b) => x * b.x + y * b.y + z * b.z;
  V3 cross(V3 b) => V3(y * b.z - z * b.y, z * b.x - x * b.z, x * b.y - y * b.x);
  double get length => _hypot3(x, y, z);
  V3 normalized() {
    var l = _hypot3(x, y, z);
    if (l == 0) l = 1;
    return V3(x / l, y / l, z / l);
  }

  List<double> toList() => [x, y, z];

  @override
  String toString() => 'V3($x, $y, $z)';
}

double _hypot3(double a, double b, double c) => math.sqrt(a * a + b * b + c * c);

double gauss(double Function() r) {
  var u = 0.0;
  var v = 0.0;
  while (u == 0) {
    u = r();
  }
  while (v == 0) {
    v = r();
  }
  return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * v);
}

const int groupPoints = 64;

/// 星雲・星座の中心: 種類ごとの slot を、64点のフィボナッチ球の点に(星雲は偶数番、星座は奇数番)。
V3 groupCenter(GalaxyGroupKind kind, int slot, String id, double ws) {
  final i = (slot * 2 + (kind == GalaxyGroupKind.constellation ? 1 : 0)) % groupPoints;
  final k = i + 0.5;
  final phi = math.acos(1 - (2 * k) / groupPoints);
  final th = math.pi * (1 + math.sqrt(5)) * k;
  final r = (kind == GalaxyGroupKind.constellation ? 62 : 50 + (hashStr(id) % 14)) * ws;
  return V3(math.cos(th) * math.sin(phi) * r, math.cos(phi) * r * 0.55, math.sin(th) * math.sin(phi) * r);
}

class NebulaPuff {
  const NebulaPuff({required this.pos, required this.rad, required this.col, required this.a});
  final V3 pos;
  final double rad;
  final Rgb col;
  final double a;
}

class LayoutGroup {
  LayoutGroup(this.g, this.center, this.spread);
  final GalaxyGroup g;
  final V3 center;

  /// 星雲: 広がり / 星座: 板の大きさ
  final double spread;
  List<NebulaPuff> puffs = const [];
  V3 normal = const V3(0, 0, 1);
  V3 right = const V3(1, 0, 0);
  V3 up = const V3(0, 1, 0);
  double s = 13;

  /// 星座: 板の上の位置(-1..1、y 上向き)
  final Map<String, (double, double)> uv = {};
  List<(String, String)> edges = const [];
}

class LayoutStar {
  const LayoutStar({required this.star, required this.pos, required this.look, required this.worldR, required this.strong, this.neb, this.con});
  final GalaxyStar star;
  String get id => star.id;
  final V3 pos;
  final StarLook look;
  final double worldR;
  final bool strong;
  final LayoutGroup? neb;
  final LayoutGroup? con;
}

class SpaceLayout {
  const SpaceLayout(this.ws, this.groups, this.stars);

  /// 星の数に合わせた空間の大きさ(1以上)
  final double ws;
  final List<LayoutGroup> groups;
  final List<LayoutStar> stars;
}

V3 planePoint(LayoutGroup g, double u, double v) => g.center + (g.right * (u * g.s) + g.up * (v * g.s));

/// 星と、見せる星雲・星座(visibleGalaxyGroups を通したもの)から空間の配置を作る。[nowMs] は今の時刻(ミリ秒)。
SpaceLayout layoutSpace(List<GalaxyStar> list, List<GalaxyGroup> groupList, int nowMs) {
  final ranks = sizeRanks(list);
  final ws = math.max(1.0, _cbrt(list.length / 500));

  // まとまり: 中心・板の向き
  final groups = <LayoutGroup>[];
  for (final g in groupList) {
    final center = groupCenter(g.kind, g.slot, g.id, ws);
    final sg = LayoutGroup(g, center, math.max(1.0, _cbrt(g.members.length / 18)));
    final layout = g.layout;
    if (g.kind == GalaxyGroupKind.constellation && layout != null) {
      // 板は中心を向く向きから 25〜70°、星座ごとに別の方向へ傾ける(計画 06 の 7-4)
      final r = rngFor(hashStr(g.id), 7);
      final inward = (center * -1).normalized();
      final ax = inward.cross(inward.y.abs() > 0.9 ? const V3(1, 0, 0) : const V3(0, 1, 0)).normalized();
      final ay = inward.cross(ax);
      final tilt = ((25 + r() * 45) * math.pi) / 180;
      final spin = r() * math.pi * 2;
      final side = ax * math.cos(spin) + ay * math.sin(spin);
      final n = (inward * math.cos(tilt) + side * math.sin(tilt)).normalized();
      final f = n * -1;
      final right = f.cross(f.y.abs() > 0.95 ? const V3(1, 0, 0) : const V3(0, 1, 0)).normalized();
      sg.normal = n;
      sg.right = right;
      sg.up = right.cross(f);
      for (final p in layout.points) {
        sg.uv[p.starId] = ((p.x - 500) / 500, (500 - p.y) / 500);
      }
      sg.edges = [
        for (final l in layout.lines)
          if (sg.uv.containsKey(l.a) && sg.uv.containsKey(l.b)) (l.a, l.b),
      ];
    }
    groups.add(sg);
  }
  final memNeb = <String, LayoutGroup>{};
  final memCon = <String, LayoutGroup>{};
  for (final sg in groups) {
    for (final m in sg.g.members) {
      (sg.g.kind == GalaxyGroupKind.nebula ? memNeb : memCon)[m.starId] = sg;
    }
  }

  // 星雲・星座に入っていない星: 空間全体に薄く散らす。新しい星ほどカメラに近い側
  final loose = list.where((s) => !memNeb.containsKey(s.id) && !memCon.containsKey(s.id)).toList()
    ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  final rankOf = <String, double>{
    for (var i = 0; i < loose.length; i++) loose[i].id: loose.length > 1 ? i / (loose.length - 1) : 0,
  };
  final stars = <LayoutStar>[];
  for (final s in list) {
    final r = rngFor(hashStr(s.id), 2);
    final neb = memNeb[s.id];
    final con = memCon[s.id];
    V3 pos;
    final uv = con?.uv[s.id];
    if (con != null && uv != null) {
      pos = planePoint(con, uv.$1, uv.$2);
    } else if (neb != null) {
      final k = neb.spread;
      final gx = gauss(r) * 7 * k;
      final gy = gauss(r) * 5 * k;
      final gz = gauss(r) * 7 * k;
      pos = neb.center + V3(gx, gy, gz);
    } else {
      final gx = gauss(r);
      final gy = gauss(r) * 0.6;
      final gz = gauss(r);
      final dir = V3(gx, gy, gz).normalized();
      pos = dir * ((22 + (rankOf[s.id] ?? 0) * 85 + r() * 10) * ws);
    }
    final look = lookFor(s, ranks[s.id] ?? 0.5, nowMs);
    // まとまりの星は少し明るく(星座は光条を最低4本)
    final p = look.p;
    if (con != null) {
      p['bright'] = p['bright']! * 1.3;
      p['glowStr'] = math.min(1.5, p['glowStr']! + 0.3);
      p['spikes'] = math.max(p['spikes']!, 4);
      p['spikeLen'] = math.max(p['spikeLen']!, 1.1);
    } else if (neb != null) {
      p['bright'] = p['bright']! * 1.1;
      p['glowStr'] = math.min(1.5, p['glowStr']! + 0.12);
    }
    stars.add(LayoutStar(
      star: s,
      pos: pos,
      look: look,
      worldR: 0.22 * p['size']!,
      strong: s.children.any((c) => c.strength == 'strong'),
      neb: neb,
      con: con,
    ));
  }
  final byId = {for (final s in stars) s.id: s};

  // 星雲のモヤ: 色はメンバーの星の色から
  for (final sg in groups) {
    if (sg.g.kind != GalaxyGroupKind.nebula) continue;
    final r = rngFor(hashStr(sg.g.id), 5);
    final k = sg.spread;
    final cols = [for (final m in sg.g.members) if (byId[m.starId] != null) byId[m.starId]!.look.base];
    final palette = cols.isNotEmpty ? [for (final c in cols) mix(c, const [150, 170, 255], 0.35)] : [<double>[150, 170, 255]];
    final n = (16 * k).round();
    sg.puffs = [
      for (var i = 0; i < n; i++)
        () {
          final gx = gauss(r) * 7 * k;
          final gy = gauss(r) * 4.5 * k;
          final gz = gauss(r) * 7 * k;
          return NebulaPuff(pos: sg.center + V3(gx, gy, gz), rad: (6 + r() * 7) * k, col: palette[i % palette.length], a: 0.05 + r() * 0.05);
        }(),
    ];
  }
  return SpaceLayout(ws, groups, stars);
}

double _cbrt(double x) => x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();
