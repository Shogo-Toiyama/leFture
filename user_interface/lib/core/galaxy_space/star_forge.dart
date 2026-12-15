// lib/core/galaxy_space/star_forge.dart
//
// 工房(Star Forge)のつまみ・プリセット・色の計算。Web の webapp/src/lib/space/starForgeCore.js と同じ値。
// starForgeCore.js は工房(contents_generation/test_codes/learning_galaxy/experiments/2026-11-24_star_visual_tool)
// から自動で作られるが、こちらは手で移したもの。工房を変えたら、ここも直して
// `node tools/galaxy_space/make_golden.mjs` → test/core/galaxy_space のテストで一致を確かめる。

import 'dart:math' as math;

/// 星の見た目のつまみ(工房と同じキー)。
typedef StarParams = Map<String, double>;

/// 色(0〜255 の RGB。計算の途中は小数)。
typedef Rgb = List<double>;

class StarParam {
  const StarParam(this.key, this.min, this.max, this.def);
  final String key;
  final double min;
  final double max;
  final double def;
}

const List<StarParam> starParams = [
  StarParam('temp', 2000, 45000, 18500),
  StarParam('size', 0.3, 1.8, 1),
  StarParam('bright', 0.2, 2, 1),
  StarParam('whiteCore', 0, 1, 0.6),
  StarParam('glow', 0, 3, 1),
  StarParam('glowStr', 0, 1.5, 0.6),
  StarParam('corona', 0, 1, 0.35),
  StarParam('coronaLen', 0, 1.5, 0.5),
  StarParam('coronaSpeed', 0, 1.5, 0.4),
  StarParam('gran', 0, 1, 0.35),
  StarParam('granScale', 1, 12, 5),
  StarParam('spots', 0, 1, 0),
  StarParam('spin', -0.5, 0.5, 0.15),
  StarParam('spikes', 0, 8, 0),
  StarParam('spikeLen', 0, 3, 1),
  StarParam('spikeWidth', 0.2, 1.5, 0.8),
  StarParam('spikeRot', 0, 180, 0),
  StarParam('twinkle', 0, 0.95, 0.2),
  StarParam('twinkleSpeed', 0, 0.95, 0.5),
  StarParam('pulse', 0, 0.05, 0),
  StarParam('pulseSpeed', 0, 1.5, 0.8),
  StarParam('ring', 0, 1, 0),
  StarParam('ringTilt', 0, 85, 70),
  StarParam('ringSize', 1.3, 4, 2.2),
  StarParam('ringWidth', 0.05, 1.2, 0.3),
  StarParam('ringTone', 0, 1, 0.5),
  StarParam('comp', 0, 40, 0),
  StarParam('compOrbit', 2, 6, 3),
  StarParam('compSpread', 0, 1, 0.5),
  StarParam('compSize', 0.03, 0.3, 0.12),
  StarParam('compSpeed', 0, 0.4, 0.25),
  StarParam('compHueVar', 0, 0.5, 0.2),
];

final Map<String, StarParam> starParamByKey = {for (final p in starParams) p.key: p};

/// つまみの既定値(毎回新しい Map)。
StarParams defaultStarParams() => {for (final p in starParams) p.key: p.def};

class StarPreset {
  const StarPreset(this.id, this.o);
  final String id;
  final Map<String, double> o;
}

const List<StarPreset> starPresets = [
  StarPreset('sun', {}),
  StarPreset('blue', {'temp': 36000, 'size': 1.25, 'bright': 1.3, 'glow': 1.6, 'glowStr': 0.8, 'corona': 0.5, 'coronaLen': 0.7, 'spikes': 6, 'spikeLen': 1.2, 'gran': 0.15, 'twinkle': 0.3, 'twinkleSpeed': 0.5}),
  StarPreset('red', {'temp': 3500, 'size': 1.7, 'bright': 0.9, 'whiteCore': 0.2, 'glow': 1.3, 'corona': 0.55, 'coronaLen': 0.35, 'coronaSpeed': 0.2, 'gran': 0.7, 'granScale': 2.5, 'spots': 0.35, 'spin': 0.08, 'twinkle': 0.05, 'twinkleSpeed': 0.4}),
  StarPreset('dwarf', {'temp': 26000, 'size': 0.45, 'bright': 1.6, 'whiteCore': 0.9, 'glow': 1.8, 'glowStr': 0.9, 'corona': 0.1, 'spikes': 4, 'spikeLen': 0.8, 'spikeWidth': 0.6, 'gran': 0, 'twinkle': 0.35, 'twinkleSpeed': 0.55}),
  StarPreset('pulsar', {'temp': 40000, 'size': 0.5, 'bright': 1.5, 'whiteCore': 0.85, 'glow': 1.5, 'glowStr': 0.95, 'corona': 0.25, 'spikes': 2, 'spikeLen': 3, 'spikeWidth': 1.1, 'pulse': 0.02, 'pulseSpeed': 1.1, 'gran': 0, 'ring': 0.4, 'ringTilt': 75, 'ringSize': 1.8, 'ringWidth': 0.2, 'ringTone': 0.85}),
  StarPreset('proto', {'temp': 8000, 'size': 0.7, 'bright': 0.85, 'glow': 1.3, 'corona': 0.3, 'gran': 0.4, 'ring': 0.8, 'ringTilt': 76, 'ringSize': 2.6, 'ringWidth': 0.9, 'ringTone': 0.15, 'twinkle': 0.1, 'twinkleSpeed': 0.4}),
  StarPreset('binary', {'temp': 23500, 'size': 0.9, 'comp': 1, 'compOrbit': 2.6, 'compSpread': 0, 'compSize': 0.3, 'compSpeed': 0.35, 'compHueVar': 0.5, 'glow': 1.1}),
  StarPreset('cluster', {'temp': 31000, 'size': 0.8, 'bright': 1.2, 'glow': 1.2, 'comp': 18, 'compOrbit': 3.2, 'compSpread': 0.85, 'compSize': 0.1, 'compSpeed': 0.2, 'compHueVar': 0.35, 'spikes': 4, 'spikeLen': 0.6}),
  StarPreset('neon', {'temp': 44500, 'size': 0.9, 'bright': 1.45, 'whiteCore': 0.85, 'glow': 2.2, 'glowStr': 0.95, 'corona': 0.35, 'spikes': 4, 'spikeLen': 1.5, 'spikeWidth': 0.7, 'spikeRot': 45, 'twinkle': 0.25, 'twinkleSpeed': 0.5, 'gran': 0}),
];

double clamp01(double v, [double a = 0, double b = 1]) => math.min(b, math.max(a, v));

const List<List<double>> _spikeWeights = [[0, 0.30], [2, 0.08], [3, 0.08], [4, 0.22], [5, 0.08], [6, 0.08], [7, 0.08], [8, 0.08]];

double pickSpikes(double u) {
  var acc = 0.0;
  final x = clamp01(u);
  for (final w in _spikeWeights) {
    acc += w[1];
    if (x <= acc) return w[0];
  }
  return 8;
}

/// JS の `+x.toFixed(n)`。
double toFixed(double x, int n) => double.parse(x.toStringAsFixed(n));

/// 瞬き・脈動が強すぎないように直す(工房と同じ)。
void enforceMotionLimits(StarParams o, [String? changedKey]) {
  if (o['twinkle']! + o['twinkleSpeed']! >= 1) {
    if (changedKey == 'twinkle') {
      o['twinkleSpeed'] = toFixed(math.max(0, 0.99 - o['twinkle']!), 2);
    } else {
      o['twinkle'] = toFixed(math.max(0, 0.99 - o['twinkleSpeed']!), 2);
    }
  }
  if (o['pulse']! * o['pulseSpeed']! >= 0.025) {
    if (changedKey == 'pulse') {
      o['pulseSpeed'] = toFixed(clamp01(0.024 / math.max(0.001, o['pulse']!), 0, 1.5), 2);
    } else {
      o['pulse'] = toFixed(clamp01(0.024 / math.max(0.01, o['pulseSpeed']!), 0, 0.05), 3);
    }
  }
}

Rgb mix(List<double> a, List<double> b, double t) => [for (var i = 0; i < 3; i++) a[i] + (b[i] - a[i]) * t];

const List<List<double>> _kelvinPalette = [
  [255, 58, 42], // 赤
  [255, 132, 45], // 橙
  [255, 222, 72], // 黄
  [255, 250, 248], // 白
  [95, 205, 255], // 水
  [55, 135, 255], // 青
  [190, 90, 255], // 紫
];

/// 色温度(K)→ 色(工房の7色を滑らかにつなぐ)。
Rgb kelvin(double k) {
  final n = _kelvinPalette.length;
  final t = clamp01((k - 2000) / (45000 - 2000)) * (n - 1);
  final i = math.min(n - 2, t.floor());
  final u = t - i;
  final s = u * u * (3 - 2 * u);
  return mix(_kelvinPalette[i], _kelvinPalette[i + 1], s);
}
