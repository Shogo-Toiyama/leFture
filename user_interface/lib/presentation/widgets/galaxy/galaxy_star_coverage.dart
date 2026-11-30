// lib/presentation/widgets/galaxy/galaxy_star_coverage.dart
import 'dart:math' as math;
import 'dart:typed_data';

/// 画面のどこを銀河の星がどれだけ覆っているか(背景の星を、銀河の後ろに隠すための目安)。
///
/// 画面を小さな格子に分け、銀河の星の位置と強さを足していく。背景の星は、そのマスの詰まり具合に応じて薄くする
/// (詰まっているほど消え、すき間では残る)。毎フレーム、銀河の星の画面上の位置から作り直すので、
/// ズーム・回転・パンのどれにもついてくる。マスの境目が目立たないよう、足したあとに周りのマスへなじませる。
class GalaxyStarCoverage {
  GalaxyStarCoverage(this.width, this.height, {this.cell = 16.0, this.strength = 0.6})
      : _cols = math.max(1, (width / cell).ceil()),
        _rows = math.max(1, (height / cell).ceil()) {
    _sum = Float32List(_cols * _rows);
  }

  final double width;
  final double height;

  /// 1マスの大きさ(px)。
  final double cell;

  /// 消えやすさ。大きいほど、少ない星で背景の星が消える。
  final double strength;

  final int _cols;
  final int _rows;
  late final Float32List _sum;
  Float32List? _blurred;

  /// 画面上の (x, y) に、強さ weight の星を足す。画面の外は無視する。
  void add(double x, double y, double weight) {
    final c = (x / cell).floor();
    final r = (y / cell).floor();
    if (c < 0 || c >= _cols || r < 0 || r >= _rows) return;
    _sum[r * _cols + c] += weight;
  }

  /// 足し終わったあとに呼ぶ。周りの8マスの半分の重みをなじませる。
  void finish() {
    final out = Float32List(_sum.length);
    for (var r = 0; r < _rows; r++) {
      for (var c = 0; c < _cols; c++) {
        var total = _sum[r * _cols + c];
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            if (dr == 0 && dc == 0) continue;
            final rr = r + dr;
            final cc = c + dc;
            if (rr < 0 || rr >= _rows || cc < 0 || cc >= _cols) continue;
            total += 0.5 * _sum[rr * _cols + cc] / 4;
          }
        }
        out[r * _cols + c] = total;
      }
    }
    _blurred = out;
  }

  /// (x, y) の背景の星をどれだけ残すか(1 = そのまま、0 = 消える)。finish() の後に呼ぶ。
  double visibilityAt(double x, double y) {
    final blurred = _blurred;
    if (blurred == null) return 1.0;
    final c = (x / cell).floor();
    final r = (y / cell).floor();
    if (c < 0 || c >= _cols || r < 0 || r >= _rows) return 1.0;
    return math.exp(-strength * blurred[r * _cols + c]);
  }
}
