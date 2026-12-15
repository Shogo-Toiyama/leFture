// lib/presentation/widgets/galaxy_space/nebula_atlas.dart
//
// 星雲のモヤの絵を全部1枚にまとめた画像(アトラス)。作るのは重いので、別スレッド(compute)で画素を作り、
// 画像にするのだけメインスレッドで行う。星空で最初に星雲を描くときに1回だけ始め、できるまでの間は、
// 呼び出し側が元の丸いモヤで描いておく(できたら engine の再描画で入れ替わる)。

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:lefture/core/galaxy_space/nebula_masks.dart';

class NebulaAtlas {
  NebulaAtlas._();

  static ui.Image? _image;
  static Future<void>? _loading;

  /// できていれば画像。まだなら null。
  static ui.Image? get image => _image;

  /// 作っている途中か(テストで、できるまで待つのに使う)
  static bool get busy => _loading != null && _image == null;

  /// 作り始める(2回目以降は同じ Future を返す)。失敗しても例外は投げない(星雲は元の丸いモヤのまま描ける)。
  static Future<void> ensure() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      final data = await compute(buildNebulaAtlasPixels, null);
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(data.pixels, data.width, data.height, ui.PixelFormat.rgba8888, done.complete);
      _image = await done.future;
    } catch (e, st) {
      debugPrint('nebula atlas failed: $e\n$st');
      _loading = null;
    }
  }

  /// テスト用: 作り直せるように、覚えているものを捨てる。
  @visibleForTesting
  static void debugReset() {
    _image?.dispose();
    _image = null;
    _loading = null;
  }
}
