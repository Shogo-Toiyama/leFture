// Flutter の GalaxyView を決まった大きさで描いて PNG にする(Web と並べて比べるため)。
// 実行: cd user_interface && flutter test ../contents_generation/test_codes/learning_galaxy_web_flutter_parity/flutter_render_test.dart
// 出力: ../contents_generation/test_codes/learning_galaxy_web_flutter_parity/patched/flutter_<stars>_<w>x<h>.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/galaxy/galaxy_data_provider.dart';
import 'package:lefture/application/galaxy/galaxy_growth.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_view.dart';

const outDir = '../contents_generation/test_codes/learning_galaxy_web_flutter_parity/patched';
const cases = [
  [274, 390, 844],
  [274, 1497, 838],
  [10, 390, 844],
  [7300, 390, 844],
];

void main() {
  testWidgets('render Flutter galaxy at fixed sizes', (tester) async {
    Directory(outDir).createSync(recursive: true);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final key = GlobalKey();
    for (final c in cases) {
      final earned = c[0];
      final w = c[1].toDouble();
      final h = c[2].toDouble();
      final look = galaxyLookForEarnedStars(earned);
      final config = look.toConfig(seed: 42).copyWith(stableGrowth: true);
      await tester.runAsync(() => container.read(galaxyDataProvider(config).future));
      tester.view.physicalSize = Size(w, h);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: w,
              height: h,
              child: GalaxyView(
                config: config,
                glowScale: look.glow,
                starScale: look.starScale,
                zoom: defaultGalaxyZoomRule.zoomFor(look.radius),
                enableAutoRotate: false,
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
        File('$outDir/flutter_${earned}_${c[1]}x${c[2]}.png').writeAsBytesSync(png);
        // ignore: avoid_print
        print('shot flutter_${earned}_${c[1]}x${c[2]}.png');
      });
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
