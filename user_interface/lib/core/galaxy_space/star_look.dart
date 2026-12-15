// lib/core/galaxy_space/star_look.dart
//
// 星1つの見た目(Web の webapp/src/lib/space/starLook.ts と同じ計算。計画 06 の 5-1、2026-12-14 決定)。
// - 土台: id から決まるランダム(プリセットを重み付きで選び、つまみを揺らす)
// - 明るさ・光条の本数 = 強さ(チャットはいちばん強い子、講義の星は控えめ)
// - 大きさ = 子の数の、出どころの中での順位
// - 色温度 = visual_attributes.color(無い星は id から)
// - 伴星 = 子と1対1(大きさ = 子の強さ、色 = 子の種類)
// - 7日以内は生まれたて(瞬き＋うっすらリング)

import 'dart:math' as math;

import 'package:lefture/core/galaxy_space/star_forge.dart';
import 'package:lefture/core/galaxy_space/star_random.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';

class Companion {
  const Companion({required this.col, required this.size, required this.orbit, required this.ph, required this.sp, required this.incl});
  final Rgb col;
  final double size;
  final double orbit;
  final double ph;
  final double sp;
  final double incl;
}

class StarLook {
  StarLook({required this.p, required this.base, required this.seed, required this.comps, required this.newborn, required this.level});

  /// つまみ(星座・星雲の星は spaceLayout が少し明るくする)
  final StarParams p;
  final Rgb base;
  final int seed;
  final List<Companion> comps;
  final bool newborn;

  /// 1 弱い / 2 中 / 3 強い / 0 講義(強さなし)
  final int level;
}

const List<(String, double)> _presetWeights = [
  ('sun', 0.28), ('blue', 0.14), ('red', 0.14), ('dwarf', 0.12), ('pulsar', 0.06),
  ('proto', 0.08), ('binary', 0.06), ('cluster', 0.04), ('neon', 0.08),
];
// 順番が大事(この順に乱数を使う。Web の Object.keys(JITTER) と同じ並び)
const List<(String, double)> _jitter = [
  ('size', 0.15), ('bright', 0.15), ('glow', 0.2), ('glowStr', 0.15), ('corona', 0.25), ('coronaLen', 0.25), ('gran', 0.3),
];
const Map<String, int> _strengthLevel = {'weak': 1, 'medium': 2, 'strong': 3};

class _LevelLook {
  const _LevelLook(this.bright, this.glowStr, this.spikes);
  final (double, double) bright;
  final double glowStr;
  final List<double> spikes;
}

const Map<int, _LevelLook> _lookByLevel = {
  0: _LevelLook((0.72, 0.9), 0.45, [0, 0, 2]),
  1: _LevelLook((0.72, 0.85), 0.45, [0, 2, 2]),
  2: _LevelLook((0.98, 1.1), 0.65, [4]),
  3: _LevelLook((1.3, 1.45), 0.9, [6, 7, 8]),
};
const double _sizeLo = 0.6;
const double _sizeHi = 1.5;
const double _tempLo = 2500;
const double _tempHi = 44000;

/// 子の種類ごとの伴星の色(工房の色相と同じ並び)
const Map<String, List<double>> kindColor = {
  'experience': [255, 186, 110],
  'trait': [130, 196, 255],
  'interest': [255, 140, 200],
  'insight': [255, 232, 120],
  'value': [140, 235, 160],
  'aspiration': [196, 150, 255],
  'idea': [120, 235, 225],
};
const Map<String, double> _compSize = {'weak': 0.6, 'medium': 1, 'strong': 1.45};
const int _newbornDays = 7;

int strengthLevel(GalaxyStar star) {
  if (star.source == 'lecture') return 0;
  var lv = 1;
  for (final c in star.children) {
    lv = math.max(lv, _strengthLevel[c.strength ?? ''] ?? 0);
  }
  return lv;
}

/// 出どころごとに、子の数の順位(0〜1。同じ数は真ん中の順位)。講義だけが大きくならないように。
Map<String, double> sizeRanks(List<GalaxyStar> stars) {
  final bySource = <String, List<int>>{};
  for (final s in stars) {
    bySource.putIfAbsent(s.source, () => []).add(s.children.length);
  }
  for (final l in bySource.values) {
    l.sort();
  }
  final out = <String, double>{};
  for (final s in stars) {
    final list = bySource[s.source]!;
    final m = list.length;
    if (m <= 1) {
      out[s.id] = 0.5;
      continue;
    }
    final n = s.children.length;
    var below = 0;
    var same = 0;
    for (final v in list) {
      if (v < n) {
        below++;
      } else if (v == n) {
        same++;
      }
    }
    out[s.id] = (below + (same - 1) / 2) / (m - 1);
  }
  return out;
}

/// [nowMs] は今の時刻(ミリ秒)。
StarLook lookFor(GalaxyStar star, double sizeRank, int nowMs) {
  final seed = hashStr(star.id);
  final r = mulberry32(hashStr('base:${star.id}'));
  var u = r();
  var presetId = 'sun';
  for (final (id, w) in _presetWeights) {
    u -= w;
    if (u <= 0) {
      presetId = id;
      break;
    }
  }
  final preset = starPresets.firstWhere((x) => x.id == presetId, orElse: () => starPresets.first);
  final p = defaultStarParams()..addAll(preset.o);
  for (final (k, j) in _jitter) {
    final par = starParamByKey[k]!;
    p[k] = clamp01(p[k]! * (1 + (r() * 2 - 1) * j), par.min, par.max);
  }
  p['spikes'] = pickSpikes(r());
  p['spikeRot'] = _jsRound(r() * 180);
  p['spin'] = toFixed(r() * 0.6 - 0.3, 2);
  p['granScale'] = toFixed(2 + r() * 8, 1);
  p['comp'] = 0; // 伴星は子ごとに色と大きさを変えるので、描画の側で描く

  final colorPos = star.color ?? mulberry32(hashStr('color:${star.id}'))();
  p['temp'] = _jsRound(_tempLo + clamp01(colorPos) * (_tempHi - _tempLo));

  final level = strengthLevel(star);
  final look = _lookByLevel[level]!;
  final rs = mulberry32(hashStr('strength:${star.id}'));
  p['bright'] = look.bright.$1 + rs() * (look.bright.$2 - look.bright.$1);
  p['glowStr'] = look.glowStr;
  p['spikes'] = look.spikes[(rs() * look.spikes.length).floor()];
  p['size'] = _sizeLo + clamp01(sizeRank) * (_sizeHi - _sizeLo);

  final ageDays = (nowMs - DateTime.parse(star.occurredAt).millisecondsSinceEpoch) / 86400000;
  final newborn = ageDays >= 0 && ageDays <= _newbornDays;
  if (newborn) {
    final f = clamp01(1 - ageDays / _newbornDays);
    p['twinkle'] = math.max(p['twinkle']!, 0.3 + 0.45 * f);
    if (p['ring']! < 0.05 && f > 0) {
      p.addAll({'ring': 0.55 * f, 'ringTone': 0.15, 'ringWidth': 0.9, 'ringSize': 2.6, 'ringTilt': 76});
    }
    enforceMotionLimits(p, 'twinkle');
  }
  enforceMotionLimits(p);

  final base = kelvin(p['temp']!);
  final comps = <Companion>[];
  for (var i = 0; i < star.children.length; i++) {
    final ch = star.children[i];
    final cr = mulberry32(u32(seed ^ imul(40 + i, 2654435761)));
    // 種類の色が無いときだけ乱数を使う(Web の `??` と同じ順番)
    final col = kindColor[ch.kind] != null ? [...kindColor[ch.kind]!] : mix(base, const [255, 255, 255], 0.2 + cr() * 0.3);
    comps.add(Companion(
      col: col,
      size: _compSize[ch.strength ?? ''] ?? 1,
      orbit: 2.3 + i * 0.55 + cr() * 0.4,
      ph: cr() * math.pi * 2,
      sp: (0.25 + cr() * 0.35) * (cr() < 0.5 ? 1 : -1),
      incl: 0.35 + cr() * 0.5,
    ));
  }
  return StarLook(p: p, base: base, seed: seed, comps: comps, newborn: newborn, level: level);
}

/// JS の Math.round(0.5 は上へ。負の数も JS と同じ)。
double _jsRound(double x) => (x + 0.5).floorToDouble();
