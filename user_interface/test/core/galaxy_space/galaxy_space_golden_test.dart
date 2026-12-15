// Web(webapp/src/lib/space)と同じ数が出るかの確認。
// golden.json は `node tools/galaxy_space/make_golden.mjs`(リポジトリの直下で)が Web のコードから作る(作り物のデータ)。

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/core/galaxy_space/space_layout.dart';
import 'package:lefture/core/galaxy_space/nebula_cloud.dart';
import 'package:lefture/core/galaxy_space/nebula_masks.dart';
import 'package:lefture/core/galaxy_space/star_forge.dart';
import 'package:lefture/core/galaxy_space/star_look.dart';
import 'package:lefture/core/galaxy_space/star_random.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';

import 'golden_data.dart';

const _tol = 1e-9;

void _near(num a, num b, String what) {
  final d = (a - b).abs();
  final scale = b.abs() > 1 ? b.abs() : 1;
  if (d > _tol * scale) fail('$what: dart $a != web $b');
}

V3 _v3(List l) => V3((l[0] as num).toDouble(), (l[1] as num).toDouble(), (l[2] as num).toDouble());

void _nearList(List<double> a, List b, String what) {
  expect(a.length, b.length, reason: what);
  for (var i = 0; i < a.length; i++) {
    _near(a[i], b[i] as num, '$what[$i]');
  }
}

void _nearParams(StarParams p, Map web, String what) {
  expect(p.keys.toSet(), web.keys.toSet(), reason: what);
  web.forEach((k, v) => _near(p[k]!, v as num, '$what.$k'));
}


void main() {
  final golden = jsonDecode(File('test/core/galaxy_space/golden.json').readAsStringSync()) as Map<String, dynamic>;

  test('hashStr', () {
    for (final e in golden['hashStr'] as List) {
      expect(hashStr(e[0] as String), e[1], reason: 'hashStr("${e[0]}")');
    }
  });

  test('mulberry32 and rngFor', () {
    for (final e in golden['mulberry32'] as List) {
      final r = mulberry32(e[0] as int);
      for (final v in e[1] as List) {
        expect(r(), v, reason: 'mulberry32(${e[0]})');
      }
    }
    for (final e in golden['rngFor'] as List) {
      final r = rngFor(e[0] as int, e[1] as int);
      for (final v in e[2] as List) {
        expect(r(), v, reason: 'rngFor(${e[0]}, ${e[1]})');
      }
    }
  });

  test('workshop tables, kelvin, pickSpikes', () {
    final params = golden['params'] as List;
    expect(starParams.length, params.length);
    for (var i = 0; i < params.length; i++) {
      final w = params[i] as List;
      expect(starParams[i].key, w[0]);
      _near(starParams[i].min, w[1] as num, '${w[0]}.min');
      _near(starParams[i].max, w[2] as num, '${w[0]}.max');
      _near(starParams[i].def, w[3] as num, '${w[0]}.def');
    }
    final presets = golden['presets'] as List;
    expect(starPresets.map((p) => p.id).toList(), presets.map((p) => p[0]).toList());
    for (var i = 0; i < presets.length; i++) {
      final o = presets[i][1] as Map;
      expect(starPresets[i].o.keys.toSet(), o.keys.toSet(), reason: 'preset ${presets[i][0]}');
      o.forEach((k, v) => _near(starPresets[i].o[k]!, v as num, 'preset ${presets[i][0]}.$k'));
    }
    for (final e in golden['kelvin'] as List) {
      _nearList(kelvin((e[0] as num).toDouble()), e[1] as List, 'kelvin(${e[0]})');
    }
    for (final e in golden['pickSpikes'] as List) {
      expect(pickSpikes((e[0] as num).toDouble()), e[1]);
    }
  });

  final stars = [for (final s in golden['stars'] as List) goldenStar(s as Map)];
  final groups = [for (final g in golden['groups'] as List) goldenGroup(g as Map)];
  final now = golden['now'] as int;

  test('sizeRanks and lookFor', () {
    final ranks = sizeRanks(stars);
    (golden['sizeRanks'] as Map).forEach((id, v) => _near(ranks[id]!, v as num, 'rank $id'));
    for (final w in golden['looks'] as List) {
      final s = stars.firstWhere((x) => x.id == w['id']);
      final look = lookFor(s, ranks[s.id] ?? 0.5, now);
      _nearParams(look.p, w['p'] as Map, 'look ${s.id}');
      _nearList(look.base, w['base'] as List, 'base ${s.id}');
      expect(look.seed, w['seed']);
      expect(look.newborn, w['newborn']);
      expect(look.level, w['level']);
      final comps = w['comps'] as List;
      expect(look.comps.length, comps.length);
      for (var i = 0; i < comps.length; i++) {
        final c = look.comps[i];
        final wc = comps[i] as Map;
        _nearList(c.col, wc['col'] as List, 'comp col');
        _near(c.size, wc['size'] as num, 'comp size');
        _near(c.orbit, wc['orbit'] as num, 'comp orbit');
        _near(c.ph, wc['ph'] as num, 'comp ph');
        _near(c.sp, wc['sp'] as num, 'comp sp');
        _near(c.incl, wc['incl'] as num, 'comp incl');
      }
    }
  });

  test('groupCenter', () {
    for (final e in golden['groupCenters'] as List) {
      final kind = e[0] == 'nebula' ? GalaxyGroupKind.nebula : GalaxyGroupKind.constellation;
      _nearList(groupCenter(kind, e[1] as int, e[2] as String, (e[3] as num).toDouble()).toList(), e[4] as List, 'center $e');
    }
  });

  test('layoutSpace: positions, planes, puffs', () {
    final L = layoutSpace(stars, groups, now);
    final w = golden['layout'] as Map;
    _near(L.ws, w['WS'] as num, 'WS');
    final ws = w['stars'] as List;
    expect(L.stars.length, ws.length);
    for (var i = 0; i < ws.length; i++) {
      final s = L.stars[i];
      final e = ws[i] as Map;
      expect(s.id, e['id']);
      _nearList(s.pos.toList(), e['pos'] as List, 'pos ${s.id}');
      _near(s.worldR, e['worldR'] as num, 'worldR');
      expect(s.strong, e['strong']);
      expect(s.neb?.g.id, e['neb']);
      expect(s.con?.g.id, e['con']);
      _nearParams(s.look.p, e['p'] as Map, 'layout p ${s.id}');
    }
    final wg = w['groups'] as List;
    for (var i = 0; i < wg.length; i++) {
      final g = L.groups[i];
      final e = wg[i] as Map;
      expect(g.g.id, e['id']);
      _nearList(g.center.toList(), e['center'] as List, 'center');
      _near(g.spread, e['spread'] as num, 'spread');
      _nearList(g.normal.toList(), e['normal'] as List, 'normal');
      _nearList(g.right.toList(), e['right'] as List, 'right');
      _nearList(g.up.toList(), e['up'] as List, 'up');
      _near(g.s, e['S'] as num, 'S');
      final uv = e['uv'] as Map;
      expect(g.uv.length, uv.length);
      uv.forEach((k, v) => _nearList([g.uv[k]!.$1, g.uv[k]!.$2], v as List, 'uv'));
      expect(g.edges.map((x) => [x.$1, x.$2]).toList(), e['edges']);
      final puffs = e['puffs'] as List;
      expect(g.puffs.length, puffs.length);
      for (var k = 0; k < puffs.length; k++) {
        final p = puffs[k] as Map;
        _nearList(g.puffs[k].pos.toList(), p['pos'] as List, 'puff pos');
        _near(g.puffs[k].rad, p['rad'] as num, 'puff rad');
        _nearList(g.puffs[k].col, p['col'] as List, 'puff col');
        _near(g.puffs[k].a, p['a'] as num, 'puff a');
      }
    }
  });

  void expectCloud(NebulaCloud c, Map e, String what) {
    _nearList(c.axis.toList(), e['axis'] as List, '$what axis');
    final lobes = e['lobes'] as List;
    expect(c.lobes.length, lobes.length, reason: '$what lobes');
    for (var k = 0; k < lobes.length; k++) {
      final w = lobes[k] as Map;
      final d = c.lobes[k];
      _nearList(d.pos.toList(), w['pos'] as List, '$what lobe[$k] pos');
      _near(d.rad, w['rad'] as num, '$what lobe[$k] rad');
      _nearList(d.col, w['col'] as List, '$what lobe[$k] col');
      _near(d.a, w['a'] as num, '$what lobe[$k] a');
      _near(d.t, w['t'] as num, '$what lobe[$k] t');
      _near(d.jit, w['jit'] as num, '$what lobe[$k] jit');
      expect(d.sp, w['sp'], reason: '$what lobe[$k] sp');
    }
    final lanes = e['lanes'] as List;
    expect(c.lanes.length, lanes.length, reason: '$what lanes');
    for (var k = 0; k < lanes.length; k++) {
      final w = lanes[k] as Map;
      final d = c.lanes[k];
      _nearList(d.pos.toList(), w['pos'] as List, '$what lane[$k] pos');
      _near(d.rad, w['rad'] as num, '$what lane[$k] rad');
      _near(d.a, w['a'] as num, '$what lane[$k] a');
      expect(d.sp, w['sp'], reason: '$what lane[$k] sp');
    }
  }

  test('nebulaCloud: 星雲のモヤと暗黒帯の形が Web と同じ', () {
    final L = layoutSpace(stars, groups, now);
    for (final e in golden['nebula'] as List) {
      final g = L.groups.firstWhere((x) => x.g.id == (e as Map)['id']);
      expectCloud(buildNebulaCloud(g.g.id, g.center, g.puffs, g.spread), e, 'cloud ${g.g.id}');
    }
  });

  test('nebulaCloud: 広がりが大きい星雲も Web と同じ(位置・大きさ・暗黒帯が広がりに合わせて拡大)', () {
    final e = golden['nebulaWide'] as Map;
    final puffs = [
      for (final p in e['puffs'] as List)
        NebulaPuff(
          pos: _v3((p as Map)['pos'] as List),
          rad: (p['rad'] as num).toDouble(),
          col: [for (final c in p['col'] as List) (c as num).toDouble()],
          a: (p['a'] as num).toDouble(),
        ),
    ];
    final c = _v3(e['center'] as List);
    expectCloud(buildNebulaCloud(e['id'] as String, c, puffs, (e['spread'] as num).toDouble()), e, 'wide');
  });

  test('nebulaMask: ノイズのモヤ絵の濃さが Web と同じ', () {
    for (final e in golden['nebulaMask'] as List) {
      final shape = e[0] as int;
      final dust = e[1] as bool;
      final u = (e[2] as num).toDouble();
      final v = (e[3] as num).toDouble();
      _near(nebulaMaskAt(shape, dust, u, v), e[4] as num, 'mask shape=$shape dust=$dust ($u,$v)');
    }
  });

  test('visibleGalaxyGroups', () {
    final ids = stars.map((s) => s.id).toSet();
    expect(visibleGalaxyGroups(groups, ids).length, 2);
    final missing = {...ids}..remove(groups[1].members.last.starId)..remove(groups[0].members.first.starId);
    final v = visibleGalaxyGroups(groups, missing);
    expect(v.length, 1);
    expect(v.single.kind, GalaxyGroupKind.nebula);
    expect(v.single.members.length, groups[0].members.length - 1);
  });
}
