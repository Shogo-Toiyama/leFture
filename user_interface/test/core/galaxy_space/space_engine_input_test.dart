// 星空の操作(Web の spaceEngine.ts と同じ動き): タップで選んで飛ぶ、空のタップで選択をやめる、ドラッグで回る、端で引き切ると戻る。

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/core/galaxy_space/space_layout.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_engine.dart';

import 'golden_data.dart';

void main() {
  const size = Size(390, 844);
  late Map<String, dynamic> golden;
  setUpAll(() => golden = jsonDecode(File('test/core/galaxy_space/golden.json').readAsStringSync()) as Map<String, dynamic>);

  ({SpaceEngine e, List<String?> picked, List<int> exits}) make() {
    final picked = <String?>[];
    final exits = <int>[];
    final e = SpaceEngine(onSelect: picked.add, onRequestExit: () => exits.add(1))
      ..viewRect = (() => Offset.zero & size)
      ..blockedRects = (() => const <Rect>[]);
    e.setStars(
      [for (final s in golden['stars'] as List) goldenStar(s as Map)],
      [for (final g in golden['groups'] as List) goldenGroup(g as Map)],
      nowMs: golden['now'] as int,
    );
    e.debugEnterSpace();
    return (e: e, picked: picked, exits: exits);
  }

  var clock = 0;
  void frame(SpaceEngine e, [int n = 1]) {
    for (var i = 0; i < n; i++) {
      clock += 16667;
      e.tick(Duration(microseconds: clock));
      final rec = ui.PictureRecorder();
      e.paint(Canvas(rec), size);
      rec.endRecording().dispose();
    }
  }

  void tap(SpaceEngine e, Offset p) {
    e.pointerDown(PointerDownEvent(pointer: 1, position: p));
    e.pointerUp(PointerUpEvent(pointer: 1, position: p));
  }

  test('tapping a star selects it and flies to it; tapping the sky clears', () {
    final m = make();
    // 近くの星へ寄ってから、その星が画面のどこにあるかを投影で求める
    final pos = ((golden['layout'] as Map)['stars'] as List)[12]['pos'] as List;
    m.e.debugSetCamera(V3((pos[0] as num).toDouble(), (pos[1] as num).toDouble(), (pos[2] as num).toDouble()), 0.6, 0.12, 9);
    frame(m.e);
    // カメラの注視点にある星は画面の中心に来る
    tap(m.e, const Offset(195, 422));
    expect(m.picked.single, isNotNull);
    expect(m.e.selectedId, m.picked.single);
    tap(m.e, const Offset(30, 800));
    expect(m.picked.last, isNull);
    expect(m.e.selectedId, isNull);
  });

  test('dragging rotates the view (no selection)', () {
    final m = make();
    frame(m.e);
    m.e.pointerDown(const PointerDownEvent(pointer: 1, position: Offset(100, 400)));
    m.e.pointerMove(const PointerMoveEvent(pointer: 1, position: Offset(200, 400)));
    m.e.pointerUp(const PointerUpEvent(pointer: 1, position: Offset(200, 400)));
    expect(m.picked, isEmpty);
  });

  test('pulling back at the edge asks to exit', () {
    final m = make();
    frame(m.e);
    for (var i = 0; i < 40 && m.exits.isEmpty; i++) {
      m.e.pointerSignal(const PointerScrollEvent(position: Offset(195, 422), scrollDelta: Offset(0, 100)));
      frame(m.e, 5);
    }
    expect(m.exits, isNotEmpty);
  });
}
