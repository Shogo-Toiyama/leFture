// lib/presentation/widgets/galaxy_space/space_engine.dart
//
// 星空View の描画と操作(Web の webapp/src/lib/space/spaceEngine.ts を移したもの。計画 07 の 5、F2)。
// できること: カメラ・投影・背景とちり・星(光の玉と伴星、近い星は工房の描き方)・操作(1本指で回す、ピンチ/ホイールで進む・戻る、
// タップで選んで飛ぶ)・名札・ワープ(銀河の星が放射状の線になって流れ、星空になって止まる。戻るときは逆)。
// まだ無いもの: 星雲のモヤと星座の絵・線(F6)。
//
// 数値と式は Web と同じにしてある(見比べるため)。座標は論理ピクセル。

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart';
import 'package:lefture/core/galaxy_space/nebula_cloud.dart';
import 'package:lefture/core/galaxy_space/nebula_masks.dart';
import 'package:lefture/core/galaxy_space/space_layout.dart';
import 'package:lefture/core/galaxy_space/star_forge.dart';
import 'package:lefture/core/galaxy_space/star_look.dart';
import 'package:lefture/core/galaxy_space/star_random.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';
import 'package:lefture/presentation/widgets/galaxy_space/constellation_art.dart';
import 'package:lefture/presentation/widgets/galaxy_space/nebula_atlas.dart';
import 'package:lefture/presentation/widgets/galaxy_space/star_painter.dart';

const double _tau = math.pi * 2;
// 星が「光の玉」から「工房と同じ見た目(光条つき)」へ移り変わる大きさ(px)の範囲
const double _detailFrom = 5;
const double _detailTo = 14;
// 工房の描き方で描く星の数(近い順)
const int _detailMax = 4;
// ワープの長さ(秒)。動きを減らす設定ではフェードだけ
const double _warpIn = 1.1;
const double _warpOut = 1.1;
const double _fade = 0.3;
const double _overThreshold = 0.30010459245033816; // Math.log(1.35)

double _lerp(double a, double b, double t) => a + (b - a) * t;
double _ease(double t) => t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;
double _smooth(double e0, double e1, double x) {
  final t = clamp01((x - e0) / (e1 - e0));
  return t * t * (3 - 2 * t);
}

String _truncate(String s, [int n = 18]) {
  final r = s.runes.toList();
  return r.length > n ? '${String.fromCharCodes(r.take(n))}…' : s;
}

bool _hit(Rect a, Rect b) => a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom;

Color _rgba(Rgb c, double a) => Color.fromRGBO(
      c[0].round().clamp(0, 255),
      c[1].round().clamp(0, 255),
      c[2].round().clamp(0, 255),
      a.clamp(0.0, 1.0),
    );

/// ワープに使う銀河の星(銀河ページで画面に描いていた位置・色・明るさ・大きさ)。
class WarpPoint {
  const WarpPoint(this.x, this.y, this.col, this.a, this.s);
  final double x, y;
  final Rgb col;
  final double a, s;
}

enum SpaceMode { idle, warpIn, space, warpOut }

/// 星空の1つの星(配置 + 毎フレームの投影)。
class SpaceStar {
  SpaceStar(this.l);
  final LayoutStar l;
  String get id => l.id;
  String get title => l.star.title;

  /// 画面の位置と奥行き(後ろにあれば null)
  (double, double, double)? pr;

  /// 画面での半径(px)
  double px = 0;
}

class _Label {
  _Label(this.since);
  double a = 0;
  double target = 1;
  double since;

  /// 名札の置き場所: side 1 = 右、-1 = 左、2 = 真上(down なら真下)。down: 星の下側
  int side = 0;
  bool down = false;

  /// 星からの離し方: 0 = ふつう、1 = 遠め(近くが線や星でふさがっているとき)
  int reach = 0;
}

class _LabelGeom {
  _LabelGeom({required this.x, required this.y, required this.ex, required this.ey, required this.hx, required this.side, required this.down, required this.box, required this.text, required this.lineFrom});
  final double x, y, ex, ey, hx;
  final int side;
  final bool down;
  final Rect box;
  final String text;
  final Offset lineFrom;
}

class _Fly {
  _Fly(this.dur, this.from, this.to);
  double t = 0;
  final double dur;
  final _CamPose from;
  final _CamPose to;
}

class _CamPose {
  const _CamPose(this.target, this.yaw, this.pitch, this.dist);
  final V3 target;
  final double yaw, pitch, dist;
}

class _Cam {
  V3 target = V3.zero;
  double yaw = 0.6, pitch = 0.12, dist = 105;
  double dMin = 2.5, dMax = 170, rMax = 170;
  V3 vel = V3.zero;
  static const double damp = 5;
  double over = 0, lastZoomOut = -1e9, idle = 0;
  _Fly? fly;
}

class _CamBasis {
  const _CamBasis(this.f, this.right, this.up, this.pos);
  final V3 f, right, up, pos;
}

class SpaceEngine extends ChangeNotifier {
  SpaceEngine({required this.onSelect, required this.onRequestExit, this.onEntered, this.onExited}) {
    final r = rngFor(77, 1);
    _bg = List.generate(420, (_) => (x: r(), y: r(), a: 0.15 + r() * 0.5, s: 0.4 + r() * 0.9, tw: r() * _tau));
    final rd = rngFor(9, 9);
    _dust = List.generate(1600, (_) => (dir: V3(gauss(rd), gauss(rd), gauss(rd)).normalized(), a: 0.1 + rd() * 0.45, s: 0.4 + rd() * 0.9));
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// 星を選んだ / 空をタップして選択をやめた
  final void Function(String? id) onSelect;

  /// 端で引き切った(銀河へ戻る)
  final VoidCallback onRequestExit;

  /// ワープが終わって星空になった
  final VoidCallback? onEntered;

  /// 逆ワープが終わった(銀河ページに戻る)
  final VoidCallback? onExited;

  /// 星空のうち、図鑑・詳細カードに隠れていない所
  Rect Function()? viewRect;

  /// 名札を置かない四角(上のボタンなど)
  List<Rect> Function()? blockedRects;

  /// 動きを減らす設定
  bool reduced = false;

  SpaceMode _mode = SpaceMode.idle;
  double _warpT = 0;
  List<WarpPoint> _warpPts = const [];
  SpaceMode get mode => _mode;
  bool get isSpace => _mode == SpaceMode.space;

  double _w = 0, _h = 0, _focal = 600;
  List<SpaceStar> _stars = [];
  Map<String, SpaceStar> _byId = {};
  Map<String, LayoutGroup> _groupById = {};
  LayoutGroup? _selectedGroup;
  double _ws = 1;
  late final List<({double x, double y, double a, double s, double tw})> _bg;
  late final List<({V3 dir, double a, double s})> _dust;
  final _Cam _c = _Cam();
  _CamBasis? _cam;
  Offset _vc = Offset.zero;
  bool _vcReady = false;
  String? _selectedId;
  final Map<String, _Label> _labels = {};
  double _labelTimer = -1e9;
  double _t = 0; // 秒
  double _dt = 0.016;
  final Map<int, Offset> _pointers = {};
  ({double x, double y, double sx, double sy, double t})? _drag;
  double? _pinch;
  double _panZoomScale = 1;

  double get _nowMs => _t * 1000;

  /// 星空を開いてからの秒(詳細カードの星を同じ時刻で動かすため)
  double get time => _t;
  bool get hasStars => _stars.isNotEmpty;
  String? get selectedId => _selectedId;

  /// 端で引いている量(0〜1)。画面の縁を光らせるのに使う
  double get overExit => clamp01(_c.over / _overThreshold);

  /// 星と、見せる星雲・星座(visibleGalaxyGroups を通したもの)を渡す
  void setStars(List<GalaxyStar> list, List<GalaxyGroup> groups, {int? nowMs}) {
    final first = _stars.isEmpty;
    final l = layoutSpace(list, groups, nowMs ?? DateTime.now().millisecondsSinceEpoch);
    _ws = l.ws;
    _c.dMax = _c.rMax = 170 * _ws;
    _stars = [for (final s in l.stars) SpaceStar(s)];
    _byId = {for (final s in _stars) s.id: s};
    _groupById = {for (final g in l.groups) g.g.id: g};
    _selectedGroup = _selectedGroup == null ? null : _groupById[_selectedGroup!.g.id];
    _labels.clear();
    if (first) {
      _c.target = V3.zero;
      _c.yaw = 0.6;
      _c.pitch = 0.12;
      _c.dist = 105 * _ws;
    }
    notifyListeners();
  }

  StarLook? lookOf(String id) => _byId[id]?.l.look;

  /// 銀河ページから入る。points: そのとき銀河ページに描いていた星
  void warpIn(List<WarpPoint> points) {
    _warpPts = points;
    _mode = SpaceMode.warpIn;
    _warpT = 0;
    _c
      ..target = V3.zero
      ..yaw = 0.6
      ..pitch = 0.12
      ..dist = 105 * _ws
      ..fly = null
      ..vel = V3.zero
      ..over = 0;
    _vcReady = false;
  }

  /// 銀河ページへ戻る(逆ワープ)
  void warpOut() {
    if (_mode != SpaceMode.space) return;
    _mode = SpaceMode.warpOut;
    _warpT = 0;
    _c.over = 0;
    _selectedId = null;
    _selectedGroup = null;
  }

  /// テスト用: ワープを飛ばして星空にする
  @visibleForTesting
  void debugEnterSpace() => _mode = SpaceMode.space;

  /// 図鑑や詳細カードから選んだとき(fly: その星へ1.2秒で飛ぶ)
  void select(String? id, {bool fly = true}) {
    _selectedId = id;
    if (id != null) _selectedGroup = null;
    if (id == null || !fly) return;
    final s = _byId[id];
    if (s == null) return;
    final va = _viewArea();
    final dist = clamp01((_focal * 4.2) / (math.min(va.width, va.height) * 0.8), _c.dMin, _c.dMax);
    _flyTo(_CamPose(s.l.pos, _c.yaw, clamp01(_c.pitch, -0.6, 0.6), dist));
  }

  /// テスト用: カメラを置く(Web と同じ位置から描いて見比べるため)
  @visibleForTesting
  void debugSetCamera(V3 target, double yaw, double pitch, double dist) {
    _c
      ..target = target
      ..yaw = yaw
      ..pitch = pitch
      ..dist = dist
      ..fly = null
      ..vel = V3.zero;
  }

  /// 図鑑から星雲・星座を選んだとき(fly: そのまとまりが収まる所へ飛ぶ。星座は正面から)
  void selectGroup(String? id, {bool fly = true}) {
    final g = id == null ? null : _groupById[id];
    _selectedGroup = g;
    if (g != null) _selectedId = null;
    if (g == null || !fly) return;
    final va = _viewArea();
    double fit(double size) => clamp01((_focal * size) / (math.min(va.width, va.height) * 0.8), _c.dMin, _c.dMax);
    if (g.g.kind == GalaxyGroupKind.constellation) {
      // 今カメラがいる側(表か裏)の正面へ
      _updateCam();
      final back = (_cam!.pos - g.center).dot(g.normal) < 0;
      final f = back ? g.normal : g.normal * -1;
      _flyTo(_CamPose(g.center, math.atan2(f.x, f.z), math.asin(clamp01(f.y, -1, 1)), fit(g.s * 2.3)));
    } else {
      _flyTo(_CamPose(g.center, _c.yaw, clamp01(_c.pitch, -0.5, 0.5), fit(30 * g.spread)));
    }
  }

  String? get selectedGroupId => _selectedGroup?.g.id;

  // ------------------------------------------------------------ layout

  void _resize(Size size) {
    if (size.width == _w && size.height == _h) return;
    _w = size.width;
    _h = size.height;
    _focal = math.min(_w, _h) * 0.95;
  }

  Rect _viewArea() {
    final r = viewRect?.call() ?? Rect.fromLTWH(0, 0, _w, _h);
    final top = math.max(r.top, 70.0);
    return Rect.fromLTRB(r.left, top, math.max(r.left + 120, r.right), math.max(top + 120, r.bottom));
  }

  bool get _isPhone => _w < 768;

  // ------------------------------------------------------------ camera

  void _updateCam() {
    final cp = math.cos(_c.pitch);
    final f = V3(cp * math.sin(_c.yaw), math.sin(_c.pitch), cp * math.cos(_c.yaw));
    final right = f.cross(const V3(0, 1, 0)).normalized();
    final up = right.cross(f);
    _cam = _CamBasis(f, right, up, _c.target - f * _c.dist);
  }

  (double, double, double)? _project(V3 p) {
    final c = _cam!;
    final d = p - c.pos;
    final z = d.dot(c.f);
    if (z < 0.4) return null;
    return (_vc.dx + (d.dot(c.right) * _focal) / z, _vc.dy - (d.dot(c.up) * _focal) / z, z);
  }

  void _flyTo(_CamPose to, [double dur = 1.2]) {
    if (reduced) dur = 0.35;
    var dy = to.yaw - _c.yaw;
    dy = math.atan2(math.sin(dy), math.cos(dy));
    _c.vel = V3.zero;
    _c.fly = _Fly(dur, _CamPose(_c.target, _c.yaw, _c.pitch, _c.dist), _CamPose(to.target, _c.yaw + dy, to.pitch, to.dist));
  }

  // ------------------------------------------------------------ input

  void pointerDown(PointerDownEvent e) {
    final p = e.localPosition;
    _pointers[e.pointer] = p;
    if (_pointers.length == 1) _drag = (x: p.dx, y: p.dy, sx: p.dx, sy: p.dy, t: _nowMs);
    if (_pointers.length == 2) {
      final v = _pointers.values.toList();
      _pinch = (v[0] - v[1]).distance;
      _drag = null;
    }
  }

  void pointerMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    final p = e.localPosition;
    _pointers[e.pointer] = p;
    if (_pointers.length == 2 && _pinch != null) {
      final v = _pointers.values.toList();
      final d = (v[0] - v[1]).distance;
      if (_pinch! > 0) _zoomBy(d / _pinch!, (v[0].dx + v[1].dx) / 2, (v[0].dy + v[1].dy) / 2);
      _pinch = d;
      return;
    }
    final drag = _drag;
    if (drag == null || _mode != SpaceMode.space) return;
    final dx = p.dx - drag.x;
    final dy = p.dy - drag.y;
    _drag = (x: p.dx, y: p.dy, sx: drag.sx, sy: drag.sy, t: drag.t);
    _c.fly = null;
    // 1本指: 上下は 2026-12-15 に逆向きにした(元は pitch + dy。Web も同じに直した)
    _c.yaw -= dx * 0.005;
    _c.pitch = clamp01(_c.pitch - dy * 0.004, -1.3, 1.3);
    _c.idle = 0;
  }

  void pointerUp(PointerEvent e) {
    final p = e.localPosition;
    final drag = _drag;
    final wasTap = e is PointerUpEvent &&
        drag != null &&
        _pointers.length == 1 &&
        (p - Offset(drag.sx, drag.sy)).distance < 6 &&
        _nowMs - drag.t < 350;
    _pointers.remove(e.pointer);
    if (_pointers.length < 2) _pinch = null;
    if (wasTap && _mode == SpaceMode.space) _tapAt(p.dx, p.dy);
    if (_pointers.isEmpty) _drag = null;
  }

  /// マウスのホイール・トラックパッドの2本指スクロール
  void pointerSignal(PointerSignalEvent e) {
    if (e is PointerScrollEvent) _zoomBy(math.exp(-e.scrollDelta.dy * 0.0015), e.localPosition.dx, e.localPosition.dy);
  }

  /// トラックパッドのピンチ(macOS・シミュレーター)
  void panZoomStart(PointerPanZoomStartEvent e) => _panZoomScale = 1;
  void panZoomUpdate(PointerPanZoomUpdateEvent e) {
    if (e.scale > 0 && _panZoomScale > 0) _zoomBy(e.scale / _panZoomScale, e.localPosition.dx, e.localPosition.dy);
    _panZoomScale = e.scale;
  }

  /// 拡大ではなく、カメラ自体が指の方へ進む/戻る。端で引き切ると銀河へ戻る。
  void _zoomBy(double ratio, double px, double py) {
    final cam = _cam;
    if (cam == null || ratio <= 0 || _mode != SpaceMode.space) return;
    _c.fly = null;
    _c.idle = 0;
    final pos = cam.pos;
    final r = pos.length;
    final u = (px - _vc.dx) / _focal;
    final v = -(py - _vc.dy) / _focal;
    final dir = (cam.f + (cam.right * u + cam.up * v)).normalized();
    final mv = ratio > 1 ? dir : dir * -1;
    final outward = mv.dot(pos) > 0;
    if (r >= _c.rMax - 0.5 && outward) {
      if (ratio < 1) {
        _c.over += -math.log(ratio);
        _c.lastZoomOut = _nowMs;
        if (_c.over >= _overThreshold) onRequestExit();
      }
      return;
    }
    _c.over = 0;
    var dNear = 1e9;
    for (final s in _stars) {
      final d = (s.l.pos - pos).length;
      if (d < dNear) dNear = d;
    }
    final k = clamp01(dNear * 1.3, 2.5, 45);
    _c.vel = _c.vel + dir * (math.log(ratio) * k * _Cam.damp);
    final nd = clamp01(dNear * 2, 6, 105 * _ws);
    _c.target = pos + cam.f * nd;
    _c.dist = nd;
  }

  void _tapAt(double x, double y) {
    SpaceStar? best;
    var bd = 1e9;
    for (final s in _stars) {
      final pr = s.pr;
      if (pr == null) continue;
      final d = math.sqrt((pr.$1 - x) * (pr.$1 - x) + (pr.$2 - y) * (pr.$2 - y)) - math.max(0, s.px * 2);
      if (d < 22 && d < bd) {
        bd = d;
        best = s;
      }
    }
    // 星をタップしたら、その星へ飛ぶ(空をタップしたら選択を外すだけ)
    if (best != null) {
      select(best.id);
    } else {
      _selectedId = null;
    }
    onSelect(best?.id);
  }

  // ------------------------------------------------------------ frame

  /// 毎フレーム(Ticker から)。elapsed: 星空を開いてからの時間
  void tick(Duration elapsed) {
    final t = elapsed.inMicroseconds / 1e6;
    final dt = math.min(0.05, math.max(0.0, t - _t));
    _t = t;
    _dt = dt;
    if (_mode == SpaceMode.warpIn || _mode == SpaceMode.warpOut) _warpT += dt;
    // ワープの終わり(描画の中ではなくここで切り替える。呼び出し先が画面を作り直せるように)
    if (_mode == SpaceMode.warpIn && _warpT >= (reduced ? _fade : _warpIn)) {
      _mode = SpaceMode.space;
      onEntered?.call();
    } else if (_mode == SpaceMode.warpOut && _warpT >= (reduced ? _fade : _warpOut)) {
      _mode = SpaceMode.idle;
      onExited?.call();
    }
    if (_mode == SpaceMode.space && _nowMs - _c.lastZoomOut > 180) _c.over *= math.exp(-dt * 7);
    if (_w > 0) {
      final va = _viewArea();
      if (!_vcReady) {
        // 入るときは画面の真ん中から(Web の warpIn と同じ)。そこから見える所の中心へ寄っていく
        _vc = Offset(_w / 2, _h / 2);
        _vcReady = true;
      }
      final k = math.min(1.0, dt * 6);
      _vc = Offset(_vc.dx + (va.center.dx - _vc.dx) * k, _vc.dy + (va.center.dy - _vc.dy) * k);
    }
    final fly = _c.fly;
    if (_mode != SpaceMode.space) {
      // ワープ中はカメラを動かさない
    } else if (fly != null) {
      fly.t += dt;
      final k = _ease(clamp01(fly.t / fly.dur));
      final a = fly.from.target;
      final b = fly.to.target;
      _c.target = V3(_lerp(a.x, b.x, k), _lerp(a.y, b.y, k), _lerp(a.z, b.z, k));
      _c.yaw = _lerp(fly.from.yaw, fly.to.yaw, k);
      _c.pitch = _lerp(fly.from.pitch, fly.to.pitch, k);
      _c.dist = _lerp(fly.from.dist, fly.to.dist, k);
      if (fly.t >= fly.dur) _c.fly = null;
    } else if (_c.vel.length > 1e-3) {
      _c.target = _c.target + _c.vel * dt;
      _c.vel = _c.vel * math.exp(-dt * _Cam.damp);
      _updateCam();
      final pos = _cam!.pos;
      final r = pos.length;
      if (r > _c.rMax) {
        _c.target = _c.target + pos * (_c.rMax / r - 1);
        final n = pos * (1 / r);
        final vo = _c.vel.dot(n);
        if (vo > 0) _c.vel = _c.vel - n * vo;
      }
    } else if (_drag == null && _pinch == null) {
      _c.idle += dt;
      // 星座を正面から見ているあいだは漂わない(絵と線がずれないように)
      final facingCon = _selectedGroup?.g.kind == GalaxyGroupKind.constellation;
      if (!reduced && !facingCon) _c.yaw += dt * 0.018 * _smooth(1.5, 4, _c.idle);
    }
    notifyListeners();
  }

  // ------------------------------------------------------------ paint

  void paint(Canvas canvas, Size size) {
    _resize(size);
    if (!_vcReady) {
      _vc = Offset(_w / 2, _h / 2);
      _vcReady = true;
    }
    switch (_mode) {
      case SpaceMode.warpIn:
        _drawWarpIn(canvas);
      case SpaceMode.warpOut:
        _drawWarpOut(canvas);
      case SpaceMode.space:
        _drawBackground(canvas, 1, 0.35);
        _drawSpace(canvas);
      case SpaceMode.idle:
        break;
    }
  }

  void _drawBackground(Canvas canvas, double cover, double starsAlpha) {
    if (cover > 0) {
      final shader = ui.Gradient.radial(
        Offset(_w * 0.5, _h * 0.5),
        math.max(_w, _h) * 0.8,
        [Color.fromRGBO(11, 16, 48, cover), Color.fromRGBO(3, 4, 11, cover)],
        null,
        TileMode.clamp,
        null,
        Offset(_w * 0.5, _h * 0.45),
        0,
      );
      canvas.drawRect(Offset.zero & Size(_w, _h), Paint()..shader = shader);
    }
    if (starsAlpha <= 0) return;
    final pts = _PointBuckets();
    for (final b in _bg) {
      final a = b.a * starsAlpha * (0.75 + 0.25 * math.sin(_t * 1.3 + b.tw));
      pts.add(b.x * _w + b.s / 2, b.y * _h + b.s / 2, a, b.s);
    }
    pts.paint(canvas, const [210, 220, 255], BlendMode.srcOver);
  }

  void _drawSpace(Canvas canvas, [double alpha = 1, double streak = 0]) {
    _updateCam();
    final cam = _cam!;
    // 遠くのちり(向きだけ。カメラと一緒に回り、近づかない)
    final dust = _PointBuckets();
    for (final d in _dust) {
      final z = d.dir.dot(cam.f);
      if (z < 0.05) continue;
      final x = _vc.dx + (d.dir.dot(cam.right) * _focal) / z;
      final y = _vc.dy - (d.dir.dot(cam.up) * _focal) / z;
      if (x < 0 || y < 0 || x > _w || y > _h) continue;
      dust.add(x + d.s / 2, y + d.s / 2, d.a * alpha, d.s);
    }
    dust.paint(canvas, const [200, 212, 255], BlendMode.plus);
    if (streak == 0) _drawGroups(canvas, alpha);

    // 星(遠い順)
    final vis = <SpaceStar>[];
    for (final s in _stars) {
      final pr = _project(s.l.pos);
      s.pr = pr;
      if (pr == null) continue;
      s.px = (s.l.worldR * _focal) / pr.$3;
      if (pr.$1 < -60 || pr.$2 < -60 || pr.$1 > _w + 60 || pr.$2 > _h + 60) continue;
      vis.add(s);
    }
    vis.sort((a, b) => b.pr!.$3.compareTo(a.pr!.$3));
    final glow = Paint()
      ..blendMode = BlendMode.plus
      ..filterQuality = FilterQuality.low;
    final dot = Paint()..blendMode = BlendMode.plus;
    final streakPaint = Paint()
      ..blendMode = BlendMode.plus
      ..strokeCap = StrokeCap.round;
    // 近い星は工房と同じ描き方に切り替わる。切り替えは一瞬ではなく、
    // 見た目の大きさが _detailFrom〜_detailTo の間で、光の玉から少しずつ移り変わる。
    final near = vis.where((s) => s.px >= _detailFrom).toList();
    final bigOnes = near.sublist(math.max(0, near.length - _detailMax)).toSet();
    for (final s in vis) {
      final (x, y, _) = s.pr!;
      final r = s.px;
      final look = s.l.look;
      final p = look.p;
      final tw = 1 - p['twinkle']! * 0.4 * (0.5 + 0.5 * math.sin(_t * (1 + p['twinkleSpeed']! * 2) + (look.seed % 17)));
      final b = clamp01(p['bright']! * tw, 0.2, 2.2) * alpha;
      if (streak > 0) {
        // ワープ中: 星が画面の中心へ向かう線になる
        streakPaint
          ..color = _rgba(mix(look.base, const [210, 225, 255], 0.5), 0.38 * alpha)
          ..strokeWidth = math.max(0.8, math.min(2.5, r * 1.5));
        canvas.drawLine(Offset(x, y), Offset(x + (_vc.dx - x) * streak, y + (_vc.dy - y) * streak), streakPaint);
        continue;
      }
      if (bigOnes.contains(s)) {
        _drawDetailStar(canvas, x, y, r, look, b, alpha, glow);
        continue;
      }
      final gs = math.max(2.2, r * 7) * math.sqrt(b);
      final ga = clamp01(b * (r < 0.6 ? 0.5 + r : 1));
      if (gs < 3.2) {
        dot.color = _rgba(mix(look.base, const [255, 255, 255], 0.45), ga);
        final d = math.max(1.0, gs * 0.55);
        canvas.drawRect(Rect.fromLTWH(x - d / 2, y - d / 2, d, d), dot);
      } else {
        final img = glowSprite(look.base);
        glow.color = Color.fromRGBO(255, 255, 255, ga);
        canvas.drawImageRect(img, const Rect.fromLTWH(0, 0, 64, 64), Rect.fromLTWH(x - gs / 2, y - gs / 2, gs, gs), glow);
      }
      if (r > 2.2) drawCompanions(canvas, x, y, r, look, _t, alpha * _smooth(2.2, 5, r));
    }
    if (streak == 0) _drawLabels(canvas, alpha);
  }

  // ------------------------------------------------------------ warp

  /// 銀河の星を、画面の中心から外へ伸びる線にして描く。色ごと・太さごと・明るさごとにまとめて描く
  void _drawStreaks(Canvas canvas, double push, double len, double ga, double cm, bool fringe) {
    final pts = _warpPts;
    final cx = _vc.dx, cy = _vc.dy;
    final step = math.max(1, (pts.length / 4000).ceil());
    final groups = <int, (Color, double, List<double>)>{};
    void add(Rgb col, double a, double w, double x0, double y0, double x1, double y1) {
      if (a <= 0.004) return;
      final ai = (clamp01(a) * 12).round();
      if (ai == 0) return;
      final wi = (w * 4).round().clamp(1, 16);
      final key = (((col[0].round() & 0xFF) << 16 | (col[1].round() & 0xFF) << 8 | (col[2].round() & 0xFF)) * 13 + ai) * 17 + wi;
      final g = groups.putIfAbsent(key, () => (_rgba(col, ai / 12), wi / 4, <double>[]));
      g.$3.addAll([x0, y0, x1, y1]);
    }

    for (var i = 0; i < pts.length; i += step) {
      final p = pts[i];
      final dx = p.x - cx, dy = p.y - cy;
      final x0 = cx + dx * (1 + push), y0 = cy + dy * (1 + push);
      final x1 = x0 + dx * len * (1 + push), y1 = y0 + dy * len * (1 + push);
      if ((x0 < -50 && x1 < -50) || (x0 > _w + 50 && x1 > _w + 50) || (y0 < -50 && y1 < -50) || (y0 > _h + 50 && y1 > _h + 50)) continue;
      final a = p.a * ga * 0.32;
      final w = p.s * (0.7 + push * 0.5);
      if (fringe) {
        add(const [255, 90, 120], a * 0.22, w, x0, y0, x1 - dx * 0.02, y1 - dy * 0.02);
        add(const [90, 140, 255], a * 0.28, w, x0 + dx * 0.02, y0 + dy * 0.02, x1 + dx * 0.04, y1 + dy * 0.04);
      }
      add(mix(p.col, const [200, 222, 255], cm), a, w, x0, y0, x1, y1);
    }
    final paint = Paint()
      ..blendMode = BlendMode.plus
      ..strokeCap = StrokeCap.round;
    for (final g in groups.values) {
      paint
        ..color = g.$1
        ..strokeWidth = g.$2;
      canvas.drawRawPoints(ui.PointMode.lines, Float32List.fromList(g.$3), paint);
    }
  }

  void _centerLight(Canvas canvas, double a) {
    if (a <= 0) return;
    canvas.drawRect(
      Offset.zero & Size(_w, _h),
      Paint()
        ..shader = ui.Gradient.radial(
          _vc,
          math.min(_w, _h) * 0.5,
          [Color.fromRGBO(220, 235, 255, clamp01(a)), const Color.fromRGBO(220, 235, 255, 0)],
        ),
    );
  }

  /// 銀河の星が放射状の線になって流れ、星空になって止まる(0〜0.25 溜め / 0.25〜0.8 流れる / 0.8〜1.1 止まる)
  void _drawWarpIn(Canvas canvas) {
    final u = _warpT;
    if (reduced) {
      final a = clamp01(u / _fade);
      _drawBackground(canvas, a, 0.35 * a);
      _drawSpace(canvas, a);
      return;
    }
    // 下の銀河ページを、星空の背景で少しずつ覆う
    _drawBackground(canvas, _smooth(0.12, 0.6, u), 0.35 * _smooth(0.6, 1.0, u));
    final push = u < 0.25 ? 0.12 * _smooth(0, 0.25, u) : 0.12 + 2.6 * math.pow(_smooth(0.25, 0.8, u), 1.6);
    final len = u < 0.25 ? 0.05 * _smooth(0, 0.25, u) : 0.05 + 0.9 * _smooth(0.25, 0.7, u);
    final ga = 1 - _smooth(0.72, 0.9, u);
    if (ga > 0) _drawStreaks(canvas, push, len, ga, _smooth(0.2, 0.6, u), u > 0.3);
    _centerLight(canvas, 0.5 * _smooth(0.05, 0.8, u) * (1 - _smooth(0.82, 1.05, u)));
    if (u > 0.7) {
      final k = _smooth(0.7, 1.1, u);
      _drawSpace(canvas, k, (1 - k) * 0.55 * (u < 1.08 ? 1 : 0));
    }
  }

  /// 星空が線になって流れ去り、銀河の星が線から元の場所へ戻る(下の銀河ページが現れる)
  void _drawWarpOut(Canvas canvas) {
    final u = _warpT;
    if (reduced) {
      final a = 1 - clamp01(u / _fade);
      _drawBackground(canvas, a, 0.35 * a);
      _drawSpace(canvas, a);
      return;
    }
    _drawBackground(canvas, 1 - _smooth(0.5, 0.95, u), 0.35 * (1 - _smooth(0.3, 0.6, u)));
    final k = _smooth(0, 0.45, u);
    if (u < 0.5) _drawSpace(canvas, 1 - _smooth(0.25, 0.5, u), 0.05 + 0.7 * k);
    _centerLight(canvas, 0.45 * _smooth(0.15, 0.4, u) * (1 - _smooth(0.55, 0.9, u)));
    if (u > 0.3) {
      final r = 1 - _smooth(0.3, 0.92, u);
      final ga = _smooth(0.3, 0.45, u) * (1 - _smooth(0.82, 0.97, u));
      if (ga > 0) _drawStreaks(canvas, 2.4 * math.pow(r, 1.6), 0.05 + 0.85 * math.pow(r, 1.2), ga, r, r > 0.4);
    }
  }

  /// 近い星: 工房と同じ描き方。まだ小さいうちは光の玉と重ねて、少しずつ移る
  void _drawDetailStar(Canvas canvas, double x, double y, double r, StarLook look, double b, double alpha, Paint glow) {
    final dk = _smooth(_detailFrom, _detailTo, r);
    if (dk < 1) {
      // 工房の見た目が濃くなる分だけ、遠景用の光の玉を薄くする(足すと明るさがほぼ一定)
      final gs0 = math.max(2.2, r * 7) * math.sqrt(b);
      glow.color = Color.fromRGBO(255, 255, 255, clamp01(b) * (1 - dk));
      canvas.drawImageRect(glowSprite(look.base), const Rect.fromLTWH(0, 0, 64, 64), Rect.fromLTWH(x - gs0 / 2, y - gs0 / 2, gs0, gs0), glow);
    }
    final p0 = look.p;
    final s = r / (0.075 * p0['size']!);
    final ext = r *
        1.15 *
        [
          1.2 + p0['glow']! * 3,
          p0['spikes']!.round() >= 2 ? 1.4 + p0['spikeLen']! * 4.2 : 0.0,
          p0['ring']! > 0.001 ? p0['ringSize']! * 1.6 : 0.0,
          3.0,
        ].reduce(math.max);
    final box = Rect.fromCenter(center: Offset(x, y), width: 2 * ext, height: 2 * ext);
    // 別の層に描き、縁を丸くぼかしてから足す(Web の bigBuf と destination-in と同じ)
    canvas.saveLayer(
      box,
      Paint()
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(255, 255, 255, clamp01(alpha * dk)),
    );
    drawStar(canvas, Offset(x, y), s, p0, look.seed, _t);
    canvas.drawRect(
      box,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ringGradient(Offset(x, y), ext * 0.72, ext, const [Color(0xFF000000), Color(0x00000000)]),
    );
    canvas.restore();
    drawCompanions(canvas, x, y, r, look, _t, alpha);
  }


  // ------------------------------------------------------------ nebulae / constellations

  static TextStyle get _groupStyle => TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.0, fontFamily: debugLabelFontFamily);
  final Map<String, TextPainter> _groupText = {};

  /// 星雲・星座の名前(真ん中を x に、文字の並びの基準線を y に置く。Web の textAlign center + fillText と同じ)
  void _groupName(Canvas canvas, String name, double x, double y, Color color) {
    final tp = _groupText.putIfAbsent(name, () => TextPainter(text: TextSpan(text: name, style: _groupStyle), textDirection: TextDirection.ltr)..layout());
    final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    canvas.saveLayer(Rect.fromLTWH(x - tp.width / 2 - 2, y - base - 2, tp.width + 4, tp.height + 4), Paint()..color = color);
    tp.paint(canvas, Offset(x - tp.width / 2, y - base));
    canvas.restore();
  }

  /// 星座ごとの、直前に描いたときの見え方(0〜1。正面・真裏で 1、横から見ると 0)
  final Map<String, double> _groupVis = {};

  @visibleForTesting
  double debugGroupVis(String id) => _groupVis[id] ?? 0;

  bool _atlasRequested = false;
  final Expando<NebulaCloud> _clouds = Expando<NebulaCloud>();
  final _AtlasBatch _gasBatch = _AtlasBatch();
  final _AtlasBatch _dustBatch = _AtlasBatch();
  // 明るいガスは、白に近づくほど増えにくい合成(screen)で重ねる(足し算だと、重なった中心が白に張り付く)
  final Paint _gasPaint = Paint()
    ..blendMode = BlendMode.screen
    ..filterQuality = FilterQuality.low;
  final Paint _dustPaint = Paint()..filterQuality = FilterQuality.low;

  /// 暗黒帯の色(宇宙の背景より暗い藍)。Web と同じく、色は20刻みにまとめる
  static final int _dustColor = _quantColor(const [3, 4, 12], 1);

  static int _q(double x) => ((x / 20).round() * 20).clamp(0, 255);

  /// 色を20刻みにまとめて、alpha(0〜1)つきの ARGB に。Web のモヤの絵は色ごとに20刻みで染めるので、見た目をそろえる。
  static int _quantColor(List<double> c, double a) =>
      ui.Color.fromARGB((a.clamp(0.0, 1.0) * 255).round(), _q(c[0]), _q(c[1]), _q(c[2])).toARGB32().toSigned(32);

  /// アトラスができるまでの、元の丸いモヤ(レイアウトの puffs をそのまま描く)
  void _drawNebulaFallback(Canvas canvas, LayoutGroup g, double k) {
    final fog = Paint()..blendMode = BlendMode.plus;
    for (final p in g.puffs) {
      final pr = _project(p.pos);
      if (pr == null) continue;
      final rad = (p.rad * _focal) / pr.$3;
      if (rad < 2) continue;
      final a = p.a * k;
      final c = Offset(pr.$1, pr.$2);
      fog.shader = ui.Gradient.radial(c, rad, [_rgba(p.col, a), _rgba(p.col, a * 0.45), _rgba(p.col, 0)], const [0, 0.5, 1]);
      canvas.drawCircle(c, rad, fog);
    }
  }

  /// 星雲1つ: 明るいガス(screen)のあとに、暗黒帯(通常の重ね)。1回の drawAtlas でそれぞれまとめて描く
  void _drawNebulaCloud(Canvas canvas, ui.Image atlas, LayoutGroup g, double near, double alpha, double boost) {
    final cloud = _clouds[g] ??= buildNebulaCloud(g.g.id, g.center, g.puffs, g.spread);
    // モヤは星雲の長い向きに沿わせて描く(画面上でのその向き)
    final c0 = _project(g.center);
    final c1 = _project(g.center + cloud.axis * 10);
    final axAng = c0 != null && c1 != null ? math.atan2(c1.$2 - c0.$2, c1.$1 - c0.$1) : 0.0;
    const cellH = nebulaMaskSize;

    _gasBatch.reset(cloud.lobes.length);
    for (final p in cloud.lobes) {
      final pr = _project(p.pos);
      if (pr == null) continue;
      final rad = (p.rad * _focal) / pr.$3;
      if (rad < 2) continue;
      // 重なりやすい中心ほど1枚あたりを弱くして、白飛びを防ぐ(Web と同じ)
      final a = p.a * (0.5 + 0.5 * _smooth(0, 0.85, p.t)) * near * alpha * boost;
      _gasBatch.add(nebulaCell(p.sp, dust: false), pr.$1, pr.$2, (rad * 1.12 * 2) / cellH, axAng + p.jit, _quantColor(p.col, a * 1.1));
    }
    // drawAtlas の色の合成は、絵が src・色が dst の役割になる(srcIn だと色が捨てられる)。dstIn で「色を、絵の濃さで切り抜く」
    if (_gasBatch.count > 0) {
      canvas.drawRawAtlas(atlas, _gasBatch.transforms, _gasBatch.rects, _gasBatch.colors, BlendMode.dstIn, null, _gasPaint);
    }

    _dustBatch.reset(cloud.lanes.length);
    for (final d in cloud.lanes) {
      final pr = _project(d.pos);
      if (pr == null) continue;
      final rad = (d.rad * _focal) / pr.$3;
      if (rad < 2) continue;
      final a = d.a * 0.55 * near * alpha;
      final argb = (_dustColor & 0x00FFFFFF) | ((a.clamp(0.0, 1.0) * 255).round() << 24);
      _dustBatch.add(nebulaCell(d.sp, dust: true), pr.$1, pr.$2, (rad * 2) / cellH, axAng, argb.toSigned(32));
    }
    if (_dustBatch.count > 0) {
      canvas.drawRawAtlas(atlas, _dustBatch.transforms, _dustBatch.rects, _dustBatch.colors, BlendMode.dstIn, null, _dustPaint);
    }
  }

  void _drawGroups(Canvas canvas, double alpha) {
    final cam = _cam!;
    // 星雲のモヤ(カメラが中に入ると薄くなる)。レイアウトのモヤ(丸く散らした大きな円)をそのまま描くと球に見えるので、
    // 雲らしく作り直したもの(ちぎれた筋のあるモヤ + 暗黒帯)を、アトラス画像から drawAtlas で描く(Web の nebulaCloud と同じ)。
    // アトラスは別スレッドで作っていて、できるまでの間は元の丸いモヤで描く。
    final atlas = NebulaAtlas.image;
    if (atlas == null && !_atlasRequested) {
      _atlasRequested = true;
      NebulaAtlas.ensure().then((_) {
        if (!_disposed) notifyListeners();
      });
    }
    for (final g in _groupById.values) {
      if (g.g.kind != GalaxyGroupKind.nebula) continue;
      final near = _smooth(4, 22, (g.center - cam.pos).length);
      final boost = identical(_selectedGroup, g) ? 1.6 : 1.0;
      if (atlas == null) {
        _drawNebulaFallback(canvas, g, near * alpha * boost);
      } else {
        _drawNebulaCloud(canvas, atlas, g, near, alpha, boost);
      }
    }
    // 星座: 正面か真裏から見たときだけ、絵と線(裏からは星の並びと一緒に絵も左右が反対に見える)。はっきり見えている星座は、線・絵・名前を名札が避けるものとして覚えておく
    _avoidRects.clear();
    _avoidSegs.clear();
    _shownCon.clear();
    for (final g in _groupById.values) {
      if (g.g.kind != GalaxyGroupKind.constellation) continue;
      final toCam = (cam.pos - g.center).normalized();
      final a = _smooth(math.cos(35 * math.pi / 180), math.cos(20 * math.pi / 180), toCam.dot(g.normal).abs()) * alpha;
      _groupVis[g.g.id] = a;
      if (a < 0.01) continue;
      final art = ArtPaths.of(g.g.art);
      if (art != null) _drawArt(canvas, g, art, a);
      final edges = Path();
      for (final (p, q) in g.edges) {
        final pa = _byId[p] == null ? null : _project(_byId[p]!.l.pos);
        final pb = _byId[q] == null ? null : _project(_byId[q]!.l.pos);
        if (pa == null || pb == null) continue;
        edges
          ..moveTo(pa.$1, pa.$2)
          ..lineTo(pb.$1, pb.$2);
        if (a > 0.3) _avoidSegs.add((Offset(pa.$1, pa.$2), Offset(pb.$1, pb.$2)));
      }
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (final (col, op, w) in const [
        (<double>[150, 195, 255], 0.16, 9.0),
        (<double>[150, 195, 255], 0.22, 4.5),
        (<double>[235, 245, 255], 0.85, 1.7),
      ]) {
        canvas.drawPath(edges, line
          ..color = _rgba(col, op * a)
          ..strokeWidth = w);
      }
      final bottom = _project(planePoint(g, 0, -1.12));
      if (bottom != null) _groupName(canvas, g.g.name, bottom.$1, bottom.$2 + 14, Color.fromRGBO(225, 235, 255, (0.9 * a).clamp(0.0, 1.0)));
      if (a > 0.3) {
        _shownCon.addAll(g.g.members.map((m) => m.starId));
        if (art != null) _addArtSegments(g, art);
        if (bottom != null) {
          final tw = _groupText[g.g.name]?.width ?? 0;
          _avoidRects.add(Rect.fromLTRB(bottom.$1 - tw / 2, bottom.$2, bottom.$1 + tw / 2, bottom.$2 + 18).inflate(4));
        }
      }
    }
    // 星雲の名前: 中心に淡く(近すぎず遠すぎないときだけ)
    for (final g in _groupById.values) {
      if (g.g.kind != GalaxyGroupKind.nebula) continue;
      final pr = _project(g.center);
      if (pr == null) continue;
      final a = _smooth(12, 30, pr.$3) * (1 - _smooth(140 * _ws, 200 * _ws, pr.$3)) * alpha * (identical(_selectedGroup, g) ? 1 : 0.7);
      if (a < 0.02) continue;
      _groupName(canvas, g.g.name, pr.$1, pr.$2, Color.fromRGBO(225, 232, 255, (0.75 * a).clamp(0.0, 1.0)));
      // 星雲の名前も名札で隠さない
      final tw = _groupText[g.g.name]?.width ?? 0;
      if (a > 0.2) _avoidRects.add(Rect.fromLTRB(pr.$1 - tw / 2, pr.$2 - 16, pr.$1 + tw / 2, pr.$2 + 4).inflate(6));
    }
  }

  /// 星座の絵の線を、画面の上の短い線分にして覚える(_drawArt と同じ平面の変換)
  void _addArtSegments(LayoutGroup g, ArtPaths art) {
    final o = _project(planePoint(g, 0, 0));
    final r = _project(planePoint(g, 1, 0));
    final u = _project(planePoint(g, 0, 1));
    if (o == null || r == null || u == null) return;
    final ax = Offset(r.$1 - o.$1, r.$2 - o.$2) / 500;
    final bx = Offset(u.$1 - o.$1, u.$2 - o.$2) / 500;
    final origin = Offset(o.$1, o.$2) - ax * 500 + bx * 500;
    Offset map(Offset p) => origin + ax * p.dx - bx * p.dy;
    for (final line in art.polylines) {
      for (var i = 1; i < line.length; i++) {
        _avoidSegs.add((map(line[i - 1]), map(line[i])));
      }
    }
  }

  /// 星座の絵(1000×1000、y 下向き)を板に貼る。板の u = (x-500)/500, v = (500-y)/500
  void _drawArt(Canvas canvas, LayoutGroup g, ArtPaths art, double a) {
    final o = _project(planePoint(g, 0, 0));
    final r = _project(planePoint(g, 1, 0));
    final u = _project(planePoint(g, 0, 1));
    if (o == null || r == null || u == null) return;
    final ax = (r.$1 - o.$1, r.$2 - o.$2);
    final bx = (u.$1 - o.$1, u.$2 - o.$2);
    final px = math.sqrt(ax.$1 * ax.$1 + ax.$2 * ax.$2) / 500;
    if (px * 1000 < 30) return;
    canvas.save();
    // Canvas 2D の transform(a, b, c, d, e, f) と同じ平面の変換
    final m = Float64List(16)
      ..[0] = ax.$1 / 500
      ..[1] = ax.$2 / 500
      ..[4] = -bx.$1 / 500
      ..[5] = -bx.$2 / 500
      ..[10] = 1
      ..[12] = o.$1 - ax.$1 + bx.$1
      ..[13] = o.$2 - ax.$2 + bx.$2
      ..[15] = 1;
    canvas.transform(m);
    paintArt(canvas, art, a, (v) => v / px);
    canvas.restore();
  }

  // ------------------------------------------------------------ labels

  /// テスト用: 名札の書体(Web と見比べるとき、Web と同じ書体を読み込んで指定する)。ふだんは端末の書体
  @visibleForTesting
  static String? debugLabelFontFamily;
  static TextStyle get _labelStyle => TextStyle(fontSize: 12, height: 1.0, fontFamily: debugLabelFontFamily);
  final Map<String, double> _textWidth = {};

  double _measure(String text) => _textWidth.putIfAbsent(text, () {
        final tp = TextPainter(text: TextSpan(text: text, style: _labelStyle), textDirection: TextDirection.ltr)..layout();
        final w = tp.width;
        tp.dispose();
        return w;
      });

  _LabelGeom _labelGeom(SpaceStar s, int side, bool down, [int reach = 0]) {
    final (x, y, _) = s.pr!;
    final text = _truncate(s.title);
    final tw = _measure(text);
    final dy = down ? 1.0 : -1.0;
    if (side == 2) {
      final ringR = s.px * 1.6;
      final ey = y + dy * (ringR + 22 + reach * 34);
      return _LabelGeom(x: x, y: y, ex: x, ey: ey, hx: x, side: side, down: down, box: Rect.fromLTWH(x - tw / 2 - 3, ey - 10, tw + 6, 16), text: text, lineFrom: Offset(x, y + dy * (ringR + 3)));
    }
    final base = math.min(70.0, s.px * 3.2);
    final off = base + reach * 40;
    final ex = x + side * (16 + off);
    final ey = y + dy * (16 + off * 0.6);
    final hx = ex + side * 12;
    final bx = side > 0 ? hx + 4 : hx - 4 - tw;
    // 線は星のすぐそばから出す(遠めに置いても、出だしは星の近く)
    final o = base * 0.75;
    return _LabelGeom(
      x: x, y: y, ex: ex, ey: ey, hx: hx, side: side, down: down,
      box: Rect.fromLTWH(bx - 3, ey - 10, tw + 6, 16), text: text, lineFrom: Offset(x + side * (3 + o), y + dy * (3 + o * 0.6)),
    );
  }

  /// 名札の置き場所の候補(好きな順)。今の場所 → 画面の中心から外側の斜め上 → 反対の斜め上 → 真上 → 斜め下 → 真下 → 同じ順で遠め
  List<(int, bool, int)> _labelOrder(SpaceStar s) {
    final pref = s.pr!.$1 - _vc.dx >= 0 ? 1 : -1;
    final l = _labels[s.id];
    return [
      if (l != null && l.side != 0) (l.side, l.down, l.reach),
      for (final reach in const [0, 1]) ...[
        (pref, false, reach),
        (-pref, false, reach),
        (2, false, reach),
        (pref, true, reach),
        (-pref, true, reach),
        (2, true, reach),
      ],
    ];
  }

  /// 名札を避ける所: 見えている星の明るい芯(円)、正面を向いた星座の線と絵(線分)、星座・星雲の名前(四角)。
  /// 星は _chooseLabels のたびに、星座と名前は毎フレーム _drawGroups で作る
  final List<(Offset, double, String)> _starDiscs = [];
  final List<Rect> _avoidRects = [];
  final List<(Offset, Offset)> _avoidSegs = [];

  /// 正面を向いて見えている星座の星(名札を優先して出す)
  final Set<String> _shownCon = {};

  /// 線分が四角に掛かるか(Liang–Barsky の切り取り)
  static bool _segHit(Offset p, Offset q, Rect r) {
    var t0 = 0.0, t1 = 1.0;
    final dx = q.dx - p.dx, dy = q.dy - p.dy;
    for (final (pp, qq) in [(-dx, p.dx - r.left), (dx, r.right - p.dx), (-dy, p.dy - r.top), (dy, r.bottom - p.dy)]) {
      if (pp == 0) {
        if (qq < 0) return false;
      } else {
        final t = qq / pp;
        if (pp < 0) {
          if (t > t1) return false;
          if (t > t0) t0 = t;
        } else {
          if (t < t0) return false;
          if (t < t1) t1 = t;
        }
      }
    }
    return true;
  }

  void _collectObstacles() {
    _starDiscs.clear();
    for (final s in _stars) {
      final pr = s.pr;
      if (pr == null || pr.$1 < -20 || pr.$2 < -20 || pr.$1 > _w + 20 || pr.$2 > _h + 20) continue;
      final r = s.px;
      // 光の玉の見た目の芯(描くときの大きさ r*7 の 3 割ほど)。点にしか見えない遠い星は避けない
      if (r * 7 < 3.2) continue;
      _starDiscs.add((Offset(pr.$1, pr.$2), math.max(5.0, r * 2.2), s.id));
    }
  }

  bool _circleHit(Rect b, Offset c, double r) {
    final dx = c.dx - c.dx.clamp(b.left, b.right);
    final dy = c.dy - c.dy.clamp(b.top, b.bottom);
    return dx * dx + dy * dy < r * r;
  }

  void _chooseLabels(double now) {
    final max = _isPhone ? 5 : 7;
    int prio(SpaceStar s) => (_selectedId == s.id ? 100 : 0) + (_shownCon.contains(s.id) ? 8 : 0) + (s.l.strong ? 6 : 0) + (s.l.look.newborn ? 4 : 0);
    final depthMax = math.max(80.0, _c.dist * 1.25);
    final va = _viewArea();
    bool inVA(Rect b) => b.left >= va.left + 4 && b.right <= va.right - 4 && b.top >= va.top && b.bottom <= va.bottom - 4;
    final cand = _stars.where((s) {
      final pr = s.pr;
      return pr != null && pr.$3 < depthMax && pr.$1 > va.left + 20 && pr.$1 < va.right - 20 && pr.$2 > va.top + 10 && pr.$2 < va.bottom - 20;
    }).toList()
      ..sort((a, b) {
        final p = prio(b) - prio(a);
        return p != 0 ? p : a.pr!.$3.compareTo(b.pr!.$3);
      });
    final candSet = cand.toSet();
    final blocked = blockedRects?.call() ?? const <Rect>[];
    _collectObstacles();
    final placed = <Rect>[];
    final keep = <String>{};

    // 置ける場所を探す。strict でないとき(選んだ星)は、星と星座を避けるのをあきらめてでも出す
    (int, bool, int)? find(SpaceStar s, {bool strict = true}) {
      for (final (side, down, reach) in _labelOrder(s)) {
        final box = _labelGeom(s, side, down, reach).box;
        if (!inVA(box) || blocked.any((r) => _hit(box, r)) || placed.any((p) => _hit(box, p))) continue;
        if (strict) {
          if (_avoidRects.any((r) => _hit(box, r))) continue;
          final pad = box.inflate(3);
          if (_avoidSegs.any((sg) => _segHit(sg.$1, sg.$2, pad))) continue;
          if (_starDiscs.any((d) => d.$3 != s.id && _circleHit(box, d.$1, d.$2))) continue;
        }
        placed.add(box);
        return (side, down, reach);
      }
      return null;
    }

    void put(SpaceStar s, (int, bool, int) at) {
      keep.add(s.id);
      final l = _labels[s.id] ?? (_labels[s.id] = _Label(now));
      if (l.target != 1) {
        l.target = 1;
        l.since = now;
      }
      l
        ..side = at.$1
        ..down = at.$2
        ..reach = at.$3;
    }

    // 選んだ星は必ず出す
    final sel = _selectedId == null ? null : _byId[_selectedId];
    if (sel != null && !keep.contains(sel.id) && sel.pr != null && candSet.contains(sel)) {
      final at = find(sel) ?? find(sel, strict: false);
      if (at != null) put(sel, at);
    }
    // 出ている名札は、置ける間は残す(出たばかりのものは、候補から外れても少しの間は残す)
    for (final e in _labels.entries.toList()) {
      if (e.value.target != 1 || keep.contains(e.key)) continue;
      final s = _byId[e.key];
      if (s == null || s.pr == null) continue;
      final young = now - e.value.since < 2000;
      if (!candSet.contains(s) && !young) continue;
      final at = find(s);
      if (at != null) put(s, at);
    }
    for (final s in cand) {
      if (keep.length >= max) break;
      if (keep.contains(s.id)) continue;
      final at = find(s);
      if (at != null) put(s, at);
    }
    for (final e in _labels.entries) {
      if (!keep.contains(e.key)) e.value.target = 0;
    }
  }

  void _drawLabels(Canvas canvas, double alpha) {
    final now = _nowMs;
    if (now - _labelTimer > 300) {
      _labelTimer = now;
      _chooseLabels(now);
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final dead = <String>[];
    for (final e in _labels.entries) {
      final l = e.value;
      l.a += (l.target - l.a) * math.min(1.0, (_dt / 0.25) * 1.6);
      if (l.a < 0.01 && l.target == 0) {
        dead.add(e.key);
        continue;
      }
      final s = _byId[e.key];
      if (s == null || s.pr == null) continue;
      final b = _labelGeom(s, l.side == 0 ? 1 : l.side, l.down, l.reach);
      final a = l.a * alpha;
      line.color = Color.fromRGBO(190, 205, 255, 0.55 * a);
      final path = Path()..moveTo(b.lineFrom.dx, b.lineFrom.dy);
      if (b.side == 2) {
        path.lineTo(b.ex, b.ey + (b.down ? -9 : 9));
      } else {
        path
          ..lineTo(b.ex, b.ey)
          ..lineTo(b.hx, b.ey);
      }
      canvas.drawPath(path, line);
      final tp = TextPainter(
        text: TextSpan(text: b.text, style: _labelStyle.copyWith(color: Color.fromRGBO(232, 238, 255, 0.92 * a))),
        textDirection: TextDirection.ltr,
      )..layout();
      final tx = b.side == 2 ? b.ex - tp.width / 2 : (b.side > 0 ? b.hx + 4 : b.hx - 4 - tp.width);
      tp.paint(canvas, Offset(tx, b.ey - tp.height / 2));
      tp.dispose();
    }
    for (final id in dead) {
      _labels.remove(id);
    }
  }

}

/// 小さな点を、明るさ 16 段 × 大きさ 3 段にまとめて描く(1点ずつ描くと数千回の描画になるため)。
class _PointBuckets {
  final Map<int, List<double>> _b = {};

  void add(double x, double y, double a, double s) {
    if (a <= 0.004) return;
    final ai = (clamp01(a) * 15).round();
    final si = s < 0.7 ? 0 : (s < 1.0 ? 1 : 2);
    (_b[ai * 4 + si] ??= []).addAll([x, y]);
  }

  static const _sizes = [0.55, 0.85, 1.15];

  void paint(Canvas canvas, List<int> rgb, BlendMode mode) {
    final p = Paint()
      ..blendMode = mode
      ..strokeCap = StrokeCap.square;
    _b.forEach((k, v) {
      p
        ..color = Color.fromRGBO(rgb[0], rgb[1], rgb[2], (k ~/ 4) / 15)
        ..strokeWidth = _sizes[k % 4];
      canvas.drawRawPoints(ui.PointMode.points, Float32List.fromList(v), p);
    });
  }
}

/// drawRawAtlas に渡す配列(位置・大きさ・向き / 絵の場所 / 色)を、毎フレーム作り直さずに使い回す入れ物。
class _AtlasBatch {
  Float32List _xf = Float32List(0);
  Float32List _rects = Float32List(0);
  Int32List _colors = Int32List(0);
  int count = 0;

  void reset(int capacity) {
    if (_colors.length < capacity) {
      _xf = Float32List(capacity * 4);
      _rects = Float32List(capacity * 4);
      _colors = Int32List(capacity);
    }
    count = 0;
  }

  /// 絵(cell: [左, 上, 右, 下])を、中心を(x, y)に、scale倍・rot回転で置く。
  void add(List<double> cell, double x, double y, double scale, double rot, int color) {
    final scos = math.cos(rot) * scale;
    final ssin = math.sin(rot) * scale;
    final ax = (cell[2] - cell[0]) / 2;
    final ay = (cell[3] - cell[1]) / 2;
    final i = count * 4;
    _xf[i] = scos;
    _xf[i + 1] = ssin;
    _xf[i + 2] = x - scos * ax + ssin * ay;
    _xf[i + 3] = y - ssin * ax - scos * ay;
    _rects[i] = cell[0];
    _rects[i + 1] = cell[1];
    _rects[i + 2] = cell[2];
    _rects[i + 3] = cell[3];
    _colors[count] = color;
    count++;
  }

  Float32List get transforms => Float32List.sublistView(_xf, 0, count * 4);
  Float32List get rects => Float32List.sublistView(_rects, 0, count * 4);
  Int32List get colors => Int32List.sublistView(_colors, 0, count);
}
