// Learning Galaxy: 銀河の星が詰まっている所では、背景の星が隠れる(消える)こと。
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_star_coverage.dart';

void main() {
  test('星が無ければ、背景の星はそのまま残る', () {
    final c = GalaxyStarCoverage(320, 640)..finish();
    expect(c.visibilityAt(160, 320), 1.0);
  });

  test('銀河の星が詰まっている所では、背景の星がほぼ消え、離れた所では残る', () {
    final c = GalaxyStarCoverage(320, 640);
    for (var i = 0; i < 60; i++) {
      c.add(160 + (i % 5), 320 + (i % 4), 0.8);
    }
    c.finish();
    expect(c.visibilityAt(162, 321), lessThan(0.01));
    // 隣のマスにも、なじませた分だけ効く
    expect(c.visibilityAt(176, 321), lessThan(0.5));
    // 離れた所は、そのまま
    expect(c.visibilityAt(20, 40), 1.0);
    expect(c.visibilityAt(300, 620), 1.0);
  });

  test('まばらな星では、少し薄くなるだけ', () {
    final c = GalaxyStarCoverage(320, 640)
      ..add(100, 100, 0.4)
      ..finish();
    final v = c.visibilityAt(100, 100);
    expect(v, greaterThan(0.6));
    expect(v, lessThan(1.0));
  });

  test('画面の外の星は数えず、外を聞いても残る', () {
    final c = GalaxyStarCoverage(320, 640)
      ..add(-10, 50, 5)
      ..add(400, 50, 5)
      ..finish();
    expect(c.visibilityAt(5, 50), 1.0);
    expect(c.visibilityAt(-10, 50), 1.0);
    expect(c.visibilityAt(400, 700), 1.0);
  });
}
