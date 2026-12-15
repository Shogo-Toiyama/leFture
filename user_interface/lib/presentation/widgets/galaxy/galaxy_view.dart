import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as v;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/galaxy/galaxy_data_provider.dart';
import 'package:lefture/application/galaxy/galaxy_state_provider.dart';
import 'package:lefture/presentation/themes/app_colors.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_star_coverage.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_engine.dart' show WarpPoint;

// 定数はクラスの外に出しておくとコンパイル時定数として扱われやすい
// ピンチで寄れる範囲の既定(成長プレビュー以外の画面はこれまでどおり)。
// 成長プレビューでは GalaxyView の minZoom / maxZoom で、既定の画角に合わせた範囲を渡す。
const double _defaultMinZoom = 1.0;
const double _defaultMaxZoom = 8.0;
// 星の大きさ・明るさ・もやを倍率に合わせて変える時の基準の範囲(1〜8)。
// ピンチの範囲を変えても、同じ倍率なら同じ見た目になるよう、ここは固定。
const double _fadeMinZoom = 1.0;
const double _fadeMaxZoom = 8.0;

// 慣性(フリック後の減衰回転)関連の定数
const double _inertiaSmoothing = 0.35; // ドラッグ中の角速度を追跡する指数移動平均の重み
const double _inertiaDecay = 0.94; // 1フレームごとの減衰率
const double _inertiaStopThresholdSq = 2.5e-7; // これ未満の角速度になったら慣性を止める

// 上限の 1.35 倍ぶん広げたら星空へ(計画 06 の 4-0。Web の GalaxyView と同じ)
final double _warpOverThreshold = math.log(1.35);

class GalaxyView extends ConsumerStatefulWidget {
  const GalaxyView({
    super.key,
    this.config = defaultGalaxyConfig,
    this.glowScale = 1.0,
    this.starScale = 1.0,
    this.enableAutoRotate = true,
    this.zoom,
    this.minZoom = _defaultMinZoom,
    this.maxZoom = _defaultMaxZoom,
    this.onZoomInfo,
    this.onWarpRequest,
  });

  /// ズームの上限に対する様子。nearMax = 上限の80%以上(「星空へ」ボタンを出す)、over = 上限を越えて広げた量(0〜1)
  final void Function(bool nearMax, double over)? onZoomInfo;

  /// 上限を越えてさらに広げ切った(星空へワープする)。null なら上限で止まるだけ
  final VoidCallback? onWarpRequest;

  /// 銀河生成パラメーター。
  final GalaxyConfig config;

  /// 中心に重ねて光らせている2枚の楕円の倍率。
  final double glowScale;

  /// 星1個ごとの大きさ・明るさの倍率。星の数が少ない小さい銀河を、点でなく星として見せるために使う。
  final double starScale;

  /// 自動回転を有効にするかどうか。
  final bool enableAutoRotate;

  /// 銀河のカメラズーム倍率（直接制御用）
  final double? zoom;

  /// ピンチで引ける限界(倍率の下限)。
  final double minZoom;

  /// ピンチで寄れる限界(倍率の上限)。
  final double maxZoom;

  @override
  ConsumerState<GalaxyView> createState() => GalaxyViewState();
}

class GalaxyViewState extends ConsumerState<GalaxyView> with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  double t = 0.0;
  int _frame = 0; // フレームカウンタをフィールドに移動

  // Camera / controls
  bool userInteracting = false;



  // 最後に描画できた銀河データ（config変更中のちらつき防止）
  GalaxyData? _lastData;

  // トラックボール操作用: 現在のウィジェットサイズ（buildのLayoutBuilderで更新）
  Size _viewSize = Size.zero;

  // 慣性回転用: 直近のドラッグの「角速度」を軸*角度のベクトルとして保持する。
  // 指を離した瞬間、この値を引き継いで減衰させながら回転を続ける。
  v.Vector3 _spinVector = v.Vector3.zero();

  // 上限を越えて広げた量(log)。指を止めると少しずつ戻る
  double _over = 0;
  DateTime _lastOverAt = DateTime.fromMillisecondsSinceEpoch(0);
  (bool, double) _lastInfo = (false, 0);

  @override
  void initState() {
    super.initState();

    _ticker = AnimationController(vsync: this, duration: const Duration(days: 99))
      ..addListener(_onTick) // リスナーメソッドを分けるとスッキリする
      ..forward();
  }

  void _onTick() {
    if (!mounted) return;
    if ((_frame++ & 1) == 1) return; // 30FPS制限
    t += 1 / 30;
    if (_over > 0 && DateTime.now().difference(_lastOverAt).inMilliseconds > 180) {
      _over *= math.exp(-(1 / 30) * 7);
      if (_over < 1e-3) _over = 0;
      _reportZoom();
    }

    final state = ref.read(galaxyStateProvider);
    if (!userInteracting) {
      if (_spinVector.length2 > _inertiaStopThresholdSq) {
        // 慣性: 指を離した時点の角速度を減衰させながら回転を続ける
        final angle = _spinVector.length;
        final axis = _spinVector.clone()..normalize();
        final q = v.Quaternion.axisAngle(axis, angle);
        final newCamRot = (q * state.camRot)..normalize();

        ref.read(galaxyStateProvider.notifier).updateState(
          camRot: newCamRot,
          zoom: state.zoom,
        );

        _spinVector = _spinVector * _inertiaDecay;
      } else {
        _spinVector = v.Vector3.zero();

        if (widget.enableAutoRotate && state.autoRotate) {
          const spin = 0.002;
          final worldUp = v.Vector3(0, 1, 0);
          final q = v.Quaternion.axisAngle(worldUp, spin);
          final newCamRot = q * state.camRot;
          newCamRot.normalize();

          ref.read(galaxyStateProvider.notifier).updateState(
            camRot: newCamRot,
            zoom: state.zoom,
          );
        }
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // --- 外部からジェスチャーを流し込むための公開メソッド ---
  void handleScaleStart(ScaleStartDetails details) {
    // 新しいドラッグを始めたら、前回の慣性の勢いは打ち消す
    _spinVector = v.Vector3.zero();
    setState(() => userInteracting = true);
  }

  void handleScaleUpdate(ScaleUpdateDetails d) {
    final state = ref.read(galaxyStateProvider);
    var newZoom = state.zoom;
    var newCamRot = state.camRot.clone();

    // Zoom
    const zoomSensitivity = 0.05;
    final s = math.pow(d.scale, zoomSensitivity).toDouble();
    final wanted = newZoom * s;
    if (widget.onWarpRequest != null && wanted > widget.maxZoom && newZoom >= widget.maxZoom - 1e-6) {
      _over += math.log(wanted / widget.maxZoom);
      _lastOverAt = DateTime.now();
      if (_over >= _warpOverThreshold) {
        _over = 0;
        widget.onWarpRequest!();
      }
    } else if (wanted < newZoom) {
      _over = 0;
    }
    newZoom = wanted.clamp(widget.minZoom, widget.maxZoom);

    // Rotation (トラックボール/アークボール方式)
    // 画面上のドラッグ前後の点を仮想球面上の3D点に投影し、その2点間の回転を
    // そのままカメラに適用する。ヨー・ピッチを別軸として毎フレーム積み上げないため、
    // ロール(傾き)が蓄積してドリフトすることがなく、常に「指の動き＝見た目の動き」が一致する。
    if (_viewSize.width > 0 && _viewSize.height > 0) {
      const sensitivity = 0.5; // 感度調整用の係数
      final current = d.localFocalPoint;
      final previous = current - d.focalPointDelta;

      final pCurr = _projectToSphere(current, _viewSize);
      final pPrev = _projectToSphere(previous, _viewSize);

      final dot = pPrev.dot(pCurr).clamp(-1.0, 1.0);
      final angle = math.acos(dot) * sensitivity;

      if (angle > 1e-6) {
        final axis = pPrev.cross(pCurr);
        if (axis.length2 > 1e-12) {
          axis.normalize();
          final qDelta = v.Quaternion.axisAngle(axis, angle);
          // スクリーン空間で求めた回転をそのままカメラ姿勢に左から掛ける
          newCamRot = (qDelta * newCamRot)..normalize();

          // 慣性用に、直近の角速度(軸*角度)を指数移動平均で追跡しておく。
          // 指を離した瞬間、最後の1フレームだけを見ると急停止のノイズを
          // 拾いやすいため、直近の勢いを滑らかにならしておく。
          final instant = axis * angle;
          _spinVector = _spinVector * (1 - _inertiaSmoothing) + instant * _inertiaSmoothing;
        }
      }
    }

    ref.read(galaxyStateProvider.notifier).updateState(
      camRot: newCamRot,
      zoom: newZoom,
    );
    _reportZoom(newZoom);
    setState(() {});
  }

  void _reportZoom([double? zoom]) {
    final cb = widget.onZoomInfo;
    if (cb == null) return;
    final z = zoom ?? ref.read(galaxyStateProvider).zoom;
    final info = (z >= widget.maxZoom * 0.8, (_over / _warpOverThreshold).clamp(0.0, 1.0));
    if (info.$1 != _lastInfo.$1 || (info.$2 - _lastInfo.$2).abs() > 0.02 || (info.$2 == 0 && _lastInfo.$2 != 0)) {
      _lastInfo = info;
      cb(info.$1, info.$2);
    }
  }

  /// 星空から戻ったとき: ズームを上限の手前(82%)に戻し、貯めた量を消す
  void settleAfterReturn() {
    _over = 0;
    final zoom = widget.maxZoom * 0.82;
    ref.read(galaxyStateProvider.notifier).setZoom(zoom);
    _reportZoom(zoom);
  }

  /// いま画面に描いている銀河の星(投影した位置・色・明るさ・大きさ)。星空へワープするときに使う。
  /// 位置と明るさの式は _GalaxyPainter と同じ。
  List<WarpPoint> warpSnapshot() {
    final data = _lastData;
    final size = _viewSize;
    if (data == null || size.isEmpty) return const [];
    final state = ref.read(galaxyStateProvider);
    final zoom = widget.zoom ?? state.zoom;
    final center = Offset(size.width * 0.5, size.height * 0.52);
    final screenMin = math.min(size.width, size.height);
    final densityScale = screenMin / 380.0;
    const fov = 1.2;
    final scale = screenMin * 0.38 * zoom;
    final z01 = ((zoom - _fadeMinZoom) / (_fadeMaxZoom - _fadeMinZoom)).clamp(0.0, 1.0).toDouble();
    final zoomT = ((zoom - 0.6) / 2.4).clamp(0.0, 1.0);
    final zoomBoost = 0.55 + 0.9 * math.pow(zoomT, 2.2);
    final baseAlphaFactor = 0.3 + 0.5 * z01;
    final m = (v.Matrix4.identity()..setRotation(state.camRot.asRotationMatrix())).storage;
    final out = <WarpPoint>[];
    for (final s in data.stars) {
      final p = s.pos;
      final rotX = m[0] * p.x + m[4] * p.y + m[8] * p.z + m[12];
      final rotY = m[1] * p.x + m[5] * p.y + m[9] * p.z + m[13];
      final rotZ = m[2] * p.x + m[6] * p.y + m[10] * p.z + m[14];
      final z = rotZ + 2.5;
      if (z <= 0.2) continue;
      final x2 = (rotX / (z * fov)) * scale + center.dx;
      final y2 = (rotY / (z * fov)) * scale + center.dy;
      if (x2 < -20 || x2 > size.width + 20 || y2 < -20 || y2 > size.height + 20) continue;
      final sizePx = (s.size / z) * zoomBoost * densityScale * widget.starScale;
      if (sizePx < 0.2) continue;
      final alpha = (s.bright / math.pow(z, 0.8) * baseAlphaFactor * (0.6 + 0.4 * widget.starScale)).clamp(0.3, 1.0) * s.opacity;
      if (alpha < 0.01) continue;
      final c = _GalaxyPainter._starPalette[s.type];
      out.add(WarpPoint(x2, y2, [c.r * 255, c.g * 255, c.b * 255], alpha, (sizePx * 2 * 1.2 * 0.3).clamp(0.4, 1.6)));
    }
    return out;
  }

  /// 画面ローカル座標を、ウィジェット中心を原点とする仮想楕円体面上の
  /// 3D点(x: 右, y: 上, z: 手前)に投影する。中心から外側にはみ出した場合は
  /// 楕円の縁（z=0）にクランプする。
  ///
  /// x/yそれぞれをウィジェットの半幅・半高で正規化するため、横長/縦長どちらの
  /// ウィジェットでも「見た目の範囲いっぱい＝操作できる範囲」になる
  /// （min(width,height)を使う円の場合、横長ウィジェットではボールが
  /// 実際の見た目よりかなり小さくなってしまう）。
  v.Vector3 _projectToSphere(Offset point, Size size) {
    final halfWidth = size.width * 0.5;
    final halfHeight = size.height * 0.5;

    // この投影結果はワールド空間ではなく、camRotがそのまま出力に使うview空間
    final nx = -(point.dx - halfWidth) / halfWidth;
    final ny = -(point.dy - halfHeight) / halfHeight;

    final lenSq = nx * nx + ny * ny;
    if (lenSq <= 1.0) {
      final nz = math.sqrt(1.0 - lenSq);
      return v.Vector3(nx, ny, nz);
    } else {
      final invLen = 1.0 / math.sqrt(lenSq);
      return v.Vector3(nx * invLen, ny * invLen, 0);
    }
  }

  void handleScaleEnd(ScaleEndDetails details) {
    setState(() => userInteracting = false);
  }

  @override
  Widget build(BuildContext context) {
    // 星field・スプライトテクスチャはgalaxyDataProviderでconfigごとにキャッシュされている。
    // watchすることで、初回のみローディングを表示し、以降同じconfigである限り
    // どのGalaxyViewインスタンスも再生成なしに即座に描画できる。
    final galaxyDataAsync = ref.watch(galaxyDataProvider(widget.config));
    // configが変わった直後(新しい銀河を生成中)は、ローディング表示に戻さず直前の銀河を描き続ける
    final current = galaxyDataAsync.value;
    if (current != null) _lastData = current;
    final shown = current ?? _lastData;

    if (shown == null) {
      return galaxyDataAsync.hasError
          ? Center(child: Icon(Icons.error_outline, color: Colors.white.withValues(alpha: 0.5)))
          : const Center(child: CircularProgressIndicator());
    }

    return Builder(
      builder: (context) {
        final galaxyData = shown;
        // プロバイダーから状態を直接読み取る（watchしないことでリビルドを防ぐ）
        final state = ref.read(galaxyStateProvider);

        return LayoutBuilder(
          builder: (context, constraints) {
            _viewSize = constraints.biggest;
            return Stack(
              children: [
                GestureDetector(
                  onScaleStart: handleScaleStart,
                  onScaleEnd: handleScaleEnd,
                  onScaleUpdate: handleScaleUpdate,
                  child: RepaintBoundary(
                    // 2. ClipRect: 画用紙からはみ出したインク（drawColor）をカットする
                    child: ClipRect(
                      child: CustomPaint(
                        painter: _GalaxyPainter(
                          stars: galaxyData.stars,
                          nebula: galaxyData.nebula,
                          bgStars: galaxyData.bgStars,
                          time: t,
                          camRot: state.camRot,
                          zoom: widget.zoom ?? state.zoom,
                          onProjected: (_) {},
                          sprite: galaxyData.sprite,
                          glowScale: widget.glowScale,
                          glowOpacity: 0.45 + 0.55 * widget.config.dustOpacity,
                          starScale: widget.starScale,
                        ),
                        isComplex: true,
                        willChange: true,
                        size: Size.infinite,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Data Classes (Immutable & Simple)
// ---------------------------------------------------------------------------

class _ProjectedStar {
  const _ProjectedStar({required this.star, required this.screen, required this.depth});
  final GalaxyStar star;
  final Offset screen;
  final double depth;
}

typedef _ProjectedCallback = void Function(List<_ProjectedStar> list);


// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _GalaxyPainter extends CustomPainter {
  _GalaxyPainter({
    required this.stars,
    required this.nebula,
    required this.bgStars,
    required this.time,
    required this.camRot,
    required this.zoom,
    required this.onProjected,
    required this.sprite,
    this.glowScale = 1.0,
    this.glowOpacity = 1.0,
    this.starScale = 1.0,
  });

  final List<GalaxyStar> stars;
  final List<GalaxyNebulaPuff> nebula;
  final List<GalaxyBgStar> bgStars;
  final double time;
  final v.Quaternion camRot;
  final double zoom;
  final _ProjectedCallback onProjected;
  final ui.Image sprite;
  final double glowScale;
  final double glowOpacity;
  final double starScale;

  // 定数を外に出して再利用可能に
  static final _bgColor = AppColors.universe.voidBackground;
  static const _nebulaPalette = [
    Color(0xFFFF5FA2), Color(0xFFFF9A3D), Color(0xFFB86BFF), Color(0xFF4FA8FF),
  ];
  static const _starPalette = [
    Color(0xFFFFFFFF), Color(0xFFB7D8FF), Color(0xFFFFE7B0), Color(0xFFFFB7B7),
  ];
  static const _glowGradientColors = [Color(0xE6D8F3FF), Color(0x7A6BCBFF), Color(0x001E1B2E)];
  static const _coreGradientColors = [Color(0x66FFB26B), Color(0x33FF4FA2), Color(0x00FF4FA2)];

  List<Color> _glowColors(List<Color> colors) => glowOpacity == 1.0
      ? colors
      : colors.map((color) => color.withValues(alpha: color.a * glowOpacity)).toList(growable: false);

  @override
  void paint(Canvas canvas, Size size) {
    // -------------------------------------------------------
    // Pre-calculation
    // -------------------------------------------------------
    canvas.drawColor(_bgColor, BlendMode.src);

    final center = Offset(size.width * 0.5, size.height * 0.52);
    final screenMin = math.min(size.width, size.height);

    // Density Fix: iPad等で星がスカスカになるのを防ぐ
    final densityScale = screenMin / 380.0;

    final fov = 1.2;
    final scale = screenMin * 0.38 * zoom;
    final z01 = ((zoom - _fadeMinZoom) / (_fadeMaxZoom - _fadeMinZoom)).clamp(0.0, 1.0).toDouble();

    // Matrix manual expansion
    final rotMatrix = v.Matrix4.identity()..setRotation(camRot.asRotationMatrix());
    final m = rotMatrix.storage;
    final m00 = m[0], m01 = m[4], m02 = m[8],  m03 = m[12];
    final m10 = m[1], m11 = m[5], m12 = m[9],  m13 = m[13];
    final m20 = m[2], m21 = m[6], m22 = m[10], m23 = m[14];

    // Sprite info
    final spriteW = sprite.width.toDouble();
    final spriteRect = Rect.fromLTWH(0, 0, spriteW, sprite.height.toDouble());
    final anchorX = spriteW / 2;
    final anchorY = sprite.height.toDouble() / 2;

    // -------------------------------------------------------
    // 0. Project galaxy stars(背景の星より先に、位置と覆っている所を求める)
    // -------------------------------------------------------
    final starTransforms = <RSTransform>[];
    final starRects = <Rect>[];
    final starColors = <Color>[];
    final projList = <_ProjectedStar>[];
    final coverage = GalaxyStarCoverage(size.width, size.height);

    final zoomT = ((zoom - 0.6) / 2.4).clamp(0.0, 1.0); // 3.0 - 0.6 = 2.4
    final zoomBoost = 0.55 + 0.9 * math.pow(zoomT, 2.2);

    // Zoom Alpha Logic
    final baseAlphaFactor = 0.3 + 0.5 * z01;

    for (final s in stars) {
      final px = s.pos.x;
      final py = s.pos.y;
      final pz = s.pos.z;

      final rotX = m00 * px + m01 * py + m02 * pz + m03;
      final rotY = m10 * px + m11 * py + m12 * pz + m13;
      final rotZ = m20 * px + m21 * py + m22 * pz + m23;

      final z = rotZ + 2.5;
      if (z <= 0.2) continue;

      final x2 = (rotX / (z * fov)) * scale + center.dx;
      final y2 = (rotY / (z * fov)) * scale + center.dy;

      // Culling (tight)
      if (x2 < -20 || x2 > size.width + 20 || y2 < -20 || y2 > size.height + 20) continue;

      projList.add(_ProjectedStar(star: s, screen: Offset(x2, y2), depth: z));

      final sizePx = (s.size / z) * zoomBoost * densityScale * starScale;
      if (sizePx < 0.2) continue;

      // Alpha calc
      final alpha = (s.bright / math.pow(z, 0.8) * baseAlphaFactor * (0.6 + 0.4 * starScale)).clamp(0.3, 1.0) * s.opacity;
      if (alpha < 0.01) continue;

      final visualScale = 1.2;
      final sScale = (sizePx * 2 * visualScale) / spriteW;

      // 銀河の星が覆っている所を数える(大きく明るい星ほど、背景の星を隠す)
      coverage.add(x2, y2, alpha * (sizePx * 2 * visualScale / 3).clamp(0.3, 1.5));

      starTransforms.add(RSTransform.fromComponents(
        rotation: 0, scale: sScale, anchorX: anchorX, anchorY: anchorY,
        translateX: x2, translateY: y2
      ));
      starRects.add(spriteRect);
      starColors.add(_starPalette[s.type].withValues(alpha: alpha));
    }


    coverage.finish();
    onProjected(projList);

    // -------------------------------------------------------
    // 1. Background Stars
    // -------------------------------------------------------
    final bgTransforms = <RSTransform>[];
    final bgRects = <Rect>[];
    final bgColors = <Color>[];
    final avoidR = screenMin * 0.14;
    final avoidRSq = avoidR * avoidR;

    for (final s in bgStars) {
      final x = s.x01 * size.width;
      final y = s.y01 * size.height;

      // Avoid center galaxy
      final dx = x - center.dx;
      final dy = y - center.dy;
      final dist2 = dx * dx + dy * dy;
      final avoid = (dist2 / avoidRSq).clamp(0.55, 1.0);

      // 銀河の星が詰まっている所(画面上)では、背景の星を薄くして消す(銀河の後ろに隠れて見える)
      final hidden = coverage.visibilityAt(x, y);
      final a = (s.baseA * avoid * hidden).clamp(0.0, 0.5);
      if (a < 0.02) continue;
      final sScale = (s.r * 2.5) * densityScale / spriteW;

      bgTransforms.add(RSTransform.fromComponents(
        rotation: 0,
        scale: sScale,
        anchorX: anchorX,
        anchorY: anchorY,
        translateX: x,
        translateY: y,
      ));
      bgRects.add(spriteRect);
      bgColors.add(Colors.white.withValues(alpha: a));
    }

    if (bgTransforms.isNotEmpty) {
      canvas.drawAtlas(
        sprite, bgTransforms, bgRects, bgColors,
        BlendMode.modulate, null, Paint()
      );
    }

    // -------------------------------------------------------
    // 2. Center Glow (Deformed by view angle)
    // -------------------------------------------------------
    final normalX = m01;
    final normalY = m11;
    final normalZ = m21;
    final tilt = normalZ.abs();
    final angle = math.atan2(normalY, normalX);

    final haze = 1.35 - 0.55 * z01;
    final coreRadius = screenMin * 0.18 * zoom * haze * glowScale;

    // Outer Glow
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.scale(0.35 + 0.65 * tilt, 1.0); // Flatten

    final glowPaint = Paint()
      ..blendMode = BlendMode.screen
      ..shader = ui.Gradient.radial(
        Offset.zero, coreRadius, _glowColors(_glowGradientColors), const [0.0, 0.3, 0.8]
      );
    canvas.drawCircle(Offset.zero, coreRadius, glowPaint);
    canvas.restore();

    // Inner Core
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.scale(0.75 + 0.25 * tilt, 1.0); // Less flattened

    final corePaint = Paint()
      ..blendMode = BlendMode.screen
      ..shader = ui.Gradient.radial(
        Offset.zero, coreRadius * 0.55, _glowColors(_coreGradientColors), const [0.0, 0.5, 1.0]
      );
    canvas.drawCircle(Offset.zero, coreRadius * 0.55, corePaint);
    canvas.restore();

    // -------------------------------------------------------
    // 3. Nebula Layer
    // -------------------------------------------------------
    final nebulaTransforms = <RSTransform>[];
    final nebulaRects = <Rect>[];
    final nebulaColors = <Color>[];
    final zoomFade = math.log(20 * z01 + 0.8) / 2;

    for (final puff in nebula) {
      final px = puff.pos.x;
      final py = puff.pos.y;
      final pz = puff.pos.z;

      final rotX = m00 * px + m01 * py + m02 * pz + m03;
      final rotY = m10 * px + m11 * py + m12 * pz + m13;
      final rotZ = m20 * px + m21 * py + m22 * pz + m23;

      final z = rotZ + 2.5;
      if (z <= 0.2) continue;

      final x2 = (rotX / (z * fov)) * scale + center.dx;
      final y2 = (rotY / (z * fov)) * scale + center.dy;

      // Culling
      if (x2 < -150 || x2 > size.width + 150 || y2 < -150 || y2 > size.height + 150) continue;

      final sizeFade = (0.35 + 0.65 * z01);
      final rPx = ((puff.radius / z) * 2.4 * sizeFade * densityScale);
      final sScale = (rPx * 2) / spriteW;

      final alpha = (puff.alpha * zoomFade).clamp(0.0, 1.0) * 0.7;
      if (alpha < 0.01) continue;

      nebulaTransforms.add(RSTransform.fromComponents(
        rotation: 0, scale: sScale, anchorX: anchorX, anchorY: anchorY,
        translateX: x2, translateY: y2
      ));
      nebulaRects.add(spriteRect);
      nebulaColors.add(_nebulaPalette[puff.colorIndex].withValues(alpha: alpha));
    }

    if (nebulaTransforms.isNotEmpty) {
      canvas.drawAtlas(
        sprite, nebulaTransforms, nebulaRects, nebulaColors,
        BlendMode.modulate, null, Paint()..blendMode = BlendMode.screen
      );
    }

    // -------------------------------------------------------
    // 4. Stars Layer(位置の計算は、背景の星の前に済ませてある)
    // -------------------------------------------------------
    if (starTransforms.isNotEmpty) {
      canvas.drawAtlas(
        sprite, starTransforms, starRects, starColors,
        BlendMode.modulate, null, Paint()..blendMode = BlendMode.screen
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GalaxyPainter oldDelegate) {
    return oldDelegate.camRot != camRot ||
           oldDelegate.zoom != zoom ||
           oldDelegate.time != time ||
           oldDelegate.stars != stars ||
           oldDelegate.nebula != nebula ||
           oldDelegate.bgStars != bgStars ||
           oldDelegate.glowScale != glowScale ||
           oldDelegate.glowOpacity != glowOpacity ||
           oldDelegate.starScale != starScale;
  }
}
