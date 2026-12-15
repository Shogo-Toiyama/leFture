import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/core/galaxy_space/nebula_cloud.dart' show nebulaShapes;
import 'package:lefture/core/galaxy_space/nebula_masks.dart';

void main() {
  test('アトラス: 全ての絵が画像の中に収まり、重ならない', () {
    final w = nebulaAtlasWidth;
    final h = nebulaAtlasHeight;
    for (final dust in [false, true]) {
      double prevRight = 0;
      for (var s = 0; s < nebulaShapes; s++) {
        final c = nebulaCell(s, dust: dust);
        expect(c[0], greaterThanOrEqualTo(0));
        expect(c[2], lessThanOrEqualTo(w));
        expect(c[1], greaterThanOrEqualTo(0));
        expect(c[3], lessThanOrEqualTo(h));
        expect(c[0], greaterThanOrEqualTo(prevRight), reason: '隣の絵と重ならない');
        expect(c[3] - c[1], nebulaMaskSize);
        prevRight = c[2];
      }
    }
    // 明るいガスの行と暗黒帯の行は重ならない
    expect(nebulaCell(0, dust: false)[3], lessThanOrEqualTo(nebulaCell(0, dust: true)[1]));
  });

  test('アトラスの画素: 縁は透明で、中のどこかに濃いところがある(別スレッドで作る重い処理の実測つき)', () {
    final sw = Stopwatch()..start();
    final px = buildNebulaAtlasPixels();
    sw.stop();
    // ignore: avoid_print
    print('buildNebulaAtlasPixels: ${sw.elapsedMilliseconds} ms (${px.width}x${px.height})');
    expect(px.pixels.length, px.width * px.height * 4);
    for (var s = 0; s < nebulaShapes; s++) {
      for (final dust in [false, true]) {
        final c = nebulaCell(s, dust: dust);
        final x0 = c[0].toInt(), y0 = c[1].toInt(), cw = (c[2] - c[0]).toInt();
        int alphaAt(int x, int y) => px.pixels[((y0 + y) * px.width + x0 + x) * 4 + 3];
        // 四隅は円の外なので透明
        expect(alphaAt(0, 0), 0);
        expect(alphaAt(cw - 1, 0), 0);
        expect(alphaAt(0, nebulaMaskSize - 1), 0);
        expect(alphaAt(cw - 1, nebulaMaskSize - 1), 0);
        // どこかに濃いところ(筋)がある
        var maxA = 0;
        for (var y = 0; y < nebulaMaskSize; y++) {
          for (var x = 0; x < cw; x++) {
            final a = alphaAt(x, y);
            if (a > maxA) maxA = a;
          }
        }
        expect(maxA, greaterThan(40), reason: 'shape=$s dust=$dust');
      }
    }
  });
}
