// lib/core/galaxy_space/star_random.dart
//
// 星空View の「id から決まるランダム」。Web(webapp/src/lib/space/starForgeCore.js の hashStr / mulberry32 / rngFor)と
// まったく同じ数を出す(星・星雲・星座の場所と見た目が Web と同じになるように)。
// JS の Math.imul・>>> 0・| 0 は32ビット整数の計算なので、ここでも32ビットに切りそろえて再現する
// (Web 版の Flutter でも壊れないよう、掛け算は16ビットずつに分けて53ビットを超えないようにしている)。
// 一致は test/core/galaxy_space/galaxy_space_golden_test.dart で確かめる。

/// 下位32ビットを符号なし(0〜2^32-1)で。JS の `x >>> 0`。
int u32(int x) => x & 0xFFFFFFFF;

/// 下位32ビットを符号つき(-2^31〜2^31-1)で。JS の `x | 0`。
int i32(int x) => (x & 0xFFFFFFFF).toSigned(32);

/// JS の Math.imul(32ビットの掛け算、結果は符号つき32ビット)。
int imul(int a, int b) {
  final ah = (a >> 16) & 0xFFFF;
  final al = a & 0xFFFF;
  final bh = (b >> 16) & 0xFFFF;
  final bl = b & 0xFFFF;
  return i32(al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16));
}

/// FNV-1a(32ビット)。JS の `for (const ch of s)` と同じく、1文字(code point)ずつ。
int hashStr(String s) {
  var h = 2166136261;
  for (final cp in s.runes) {
    h = imul(u32(h) ^ cp, 16777619);
  }
  return u32(h);
}

/// mulberry32: 0以上1未満の数を順に返す関数。
double Function() mulberry32(int seed) {
  var a = i32(seed);
  return () {
    a = i32(a + 0x6D2B79F5);
    var t = imul(a ^ (u32(a) >> 15), 1 | a);
    t = i32(i32(t + imul(t ^ (u32(t) >> 7), 61 | t)) ^ t);
    return u32(t ^ (u32(t) >> 14)) / 4294967296;
  };
}

/// 同じ seed から、用途(stream)ごとに別の並びを作る。
double Function() rngFor(int seed, int stream) => mulberry32(u32(seed ^ imul(stream + 1, 2654435761)));

/// 2次元の格子点のハッシュ(0以上1未満)。表面の模様に使う。
double h2(int x, int y, int s) {
  var h = s ^ imul(x, 374761393) ^ imul(y, 668265263);
  h = imul(h ^ (u32(h) >> 13), 1274126177);
  return u32(h ^ (u32(h) >> 16)) / 4294967296;
}
