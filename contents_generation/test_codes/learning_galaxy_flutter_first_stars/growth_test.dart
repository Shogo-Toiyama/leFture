import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/galaxy/galaxy_data_provider.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_view.dart';
import 'package:lefture/application/galaxy/galaxy_growth.dart';

void main() {
  test('the first ten earned stars each appear as one galaxy star', () {
    for (final earned in [0, 1, 3, 10]) {
      expect(
        galaxyLookForEarnedStars(earned).totalStars,
        earned,
        reason: 'earned $earned',
      );
    }
  });

  test('dust joins the existing growth curve at 140 earned stars', () {
    const expected = {
      11: 12,
      20: 140,
      40: 604,
      80: 1430,
      139: 2174,
      140: 2182,
      540: 4500,
    };
    for (final entry in expected.entries) {
      expect(
        galaxyLookForEarnedStars(entry.key).totalStars,
        entry.value,
        reason: 'earned ${entry.key}',
      );
    }
    var previous = 0;
    for (var earned = 0; earned <= 140; earned++) {
      final next = galaxyLookForEarnedStars(earned).totalStars;
      expect(next, greaterThanOrEqualTo(previous), reason: 'earned $earned');
      previous = next;
    }
  });

  testWidgets(
    'Flutter draws the newborn glow and adds the first stars near the bulge',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      const cases = [0, 1, 3, 10, 11];
      final renderKey = GlobalKey();

      final data = (await tester.runAsync(() async {
        final result = <int, GalaxyData>{};
        for (final earned in cases) {
          final look = galaxyLookForEarnedStars(earned);
          final config = look.toConfig().copyWith(stableGrowth: true);
          result[earned] = await container.read(
            galaxyDataProvider(config).future,
          );
        }
        return result;
      }))!;
      final bulge = data[11]!.stars.singleWhere((star) => star.id == 'bulge_0');
      final firstAtEleven = data[11]!.stars.where(
        (star) => star.id.startsWith('first_'),
      );
      expect(firstAtEleven, hasLength(10));
      for (final star in firstAtEleven) {
        expect(star.size / bulge.size, closeTo(1.14, .001));
        expect(
          star.pos.length / galaxyLookForEarnedStars(11).radius,
          inInclusiveRange(.046, .067),
        );
        expect(star.opacity, 1);
      }
      expect(bulge.opacity, inExclusiveRange(.35, .36));
      final firstAtOne = data[1]!.stars.single;
      final firstAtElevenPosition =
          firstAtEleven.first.pos / galaxyLookForEarnedStars(11).radius;
      expect(
        (firstAtOne.pos / galaxyLookForEarnedStars(1).radius -
                firstAtElevenPosition)
            .length,
        lessThan(1e-10),
      );
      print(
        'First star size / bulge size: ${(firstAtEleven.first.size / bulge.size).toStringAsFixed(2)}',
      );

      String? previous;
      for (final earned in cases) {
        final look = galaxyLookForEarnedStars(earned);
        expect(data[earned]!.stars, hasLength(earned == 11 ? 12 : earned));
        final config = look.toConfig().copyWith(stableGrowth: true);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Center(
                child: RepaintBoundary(
                  key: renderKey,
                  child: SizedBox(
                    width: 380,
                    height: 320,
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
            ),
          ),
        );
        await tester.pump();
        await tester.runAsync(() async {
          final boundary =
              renderKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final pixels = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          final center = (166 * image.width + 190) * 4;
          final edge = (166 * image.width + 379) * 4;
          expect(
            pixels.getUint8(center + 2),
            greaterThan(pixels.getUint8(edge + 2) + 30),
          );
          final png = (await image.toByteData(format: ui.ImageByteFormat.png))!
              .buffer
              .asUint8List();
          final signature = png.join(',');
          expect(signature, isNot(previous));
          previous = signature;
          final directory = Platform.environment['GALAXY_FLUTTER_SNAPSHOTS'];
          if (directory != null)
            await File('$directory/earned_$earned.png').writeAsBytes(png);
          image.dispose();
        });
      }
    },
  );
}
