// lib/presentation/widgets/ai_chat/chat_star_burst_effect.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/chat/chat_star_burst.dart';
import 'package:lefture/presentation/widgets/ai_chat/chat_colors.dart';

/// Learning Galaxy: チャットで星が生まれたときの「星の誕生エフェクト」。入力欄(child)を包んで使う。
///
/// 試作: contents_generation/test_codes/learning_galaxy/experiments/2026-11-29_star_birth_effect/index.html
/// - 入力欄の枠を光が一周し、枠の内側がふわっと灯る(紙は濃い金の太い光)
/// - 送信ボタンがふわっと光る
/// - 送信ボタンのあたりから、生まれた星の数だけ光の粒が少しずつずれて弾け、真上から左へ60°の扇に飛んで消える
///   (飛ぶ距離は粒ごとにばらばら)。粒は五角形の星ではなく、光の芯・光の輪・十字のきらめき・星屑
/// - 紙(明るい地)は足して光らせても見えないので、粒の下に暖かい影を敷いてから光を足す
/// 振動はまだ付けない(アプリ全体の振動は、あとでまとめて入れる予定)。「動きを減らす」設定では、粒は動かさずその場で灯って消える。
class ChatStarBurstEffect extends ConsumerStatefulWidget {
  const ChatStarBurstEffect({
    super.key,
    required this.colors,
    required this.child,
    this.borderRadius = 22,
  });

  final ChatColors colors;
  final Widget child;
  final double borderRadius;

  @override
  ConsumerState<ChatStarBurstEffect> createState() => _ChatStarBurstEffectState();
}

/// 粒が飛び出せるように、入力欄の上と左右に描く余白(px)。
const _overflowTop = 240.0;
const _overflowSide = 14.0;

/// 入力欄の右下からの、送信ボタンの中心の位置(chat_composer の余白 4,4,6,4 + 枠 1 + ボタン 36 + 下の余白 2)。
const _sendFromRight = 25.0;
const _sendFromBottom = 25.0;

class _ChatStarBurstEffectState extends ConsumerState<ChatStarBurstEffect>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 2300);

  late final AnimationController _controller = AnimationController(vsync: this, duration: _duration);
  final _random = math.Random();
  List<_Spark> _sparks = const [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _play(int count) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final n = count.clamp(1, 12);
    const from = -150.0, to = -90.0; // 真上(-90°)から左へ60°(-150°)
    _sparks = [
      for (var i = 0; i < n; i++)
        _Spark(
          angle: ((n == 1 ? -120.0 : from + (to - from) * i / (n - 1)) + (_random.nextDouble() - 0.5) * 6) * math.pi / 180,
          distance: reduce ? 0 : 70 + _random.nextDouble() * 150,
          bornMs: 40 + i * 75 + _random.nextDouble() * 45,
          lifeMs: reduce ? 900 : 1250 + _random.nextDouble() * 300,
          size: 2.8 + _random.nextDouble() * 1.2,
          twinkle: _random.nextDouble() * math.pi * 2,
          dust: [
            for (var d = 0; d < 4; d++)
              _Dust(
                angle: _random.nextDouble() * math.pi * 2,
                radius: 4 + _random.nextDouble() * 7,
                size: 0.7 + _random.nextDouble() * 0.8,
              ),
          ],
        ),
    ];
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ChatStarBurst?>(chatStarBurstProvider, (previous, next) {
      if (next != null && next.seq != previous?.seq) _play(next.count);
    });
    final paper = widget.colors.sheet == ChatColors.paper.sheet;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned(
          left: -_overflowSide,
          right: -_overflowSide,
          top: -_overflowTop,
          bottom: 0,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => _controller.isAnimating
                  ? CustomPaint(
                      painter: _StarBurstPainter(
                        ms: _controller.value * _duration.inMilliseconds,
                        sparks: _sparks,
                        paper: paper,
                        accent: widget.colors.accent,
                        radius: widget.borderRadius,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

class _Spark {
  const _Spark({
    required this.angle,
    required this.distance,
    required this.bornMs,
    required this.lifeMs,
    required this.size,
    required this.twinkle,
    required this.dust,
  });

  final double angle;
  final double distance;
  final double bornMs;
  final double lifeMs;
  final double size;
  final double twinkle;
  final List<_Dust> dust;
}

class _Dust {
  const _Dust({required this.angle, required this.radius, required this.size});

  final double angle;
  final double radius;
  final double size;
}

class _StarBurstPainter extends CustomPainter {
  _StarBurstPainter({
    required this.ms,
    required this.sparks,
    required this.paper,
    required this.accent,
    required this.radius,
  });

  final double ms;
  final List<_Spark> sparks;
  final bool paper;
  final Color accent;
  final double radius;

  // 宇宙: 金の光を足す。紙: 濃い金の光 + 粒の下の暖かい影(試作の「影を敷く」)
  static const _uniCore = Color(0xFFFFF8E6);
  static const _uniHalo = Color(0xFFFFC440);
  static const _paperCore = Color(0xFFFFFAF0);
  static const _paperHalo = Color(0xFFFAA60A);
  static const _paperShade = Color(0xFF5A3408);
  static const _paperFlare = Color(0xFFFFE9A0);

  static const _glowMs = 900.0;
  static const _sendMs = 1100.0;

  @override
  void paint(Canvas canvas, Size size) {
    // 入力欄の位置(この描画の中での座標)
    final box = Rect.fromLTWH(_overflowSide, _overflowTop, size.width - _overflowSide * 2, size.height - _overflowTop);
    final rrect = RRect.fromRectAndRadius(box, Radius.circular(radius));
    final send = Offset(box.right - _sendFromRight, box.bottom - _sendFromBottom);
    _paintBorder(canvas, rrect, box);
    _paintSend(canvas, send);
    _paintSparks(canvas, send);
  }

  /// 枠を一周する光と、内側の灯り。
  void _paintBorder(Canvas canvas, RRect rrect, Rect box) {
    if (ms > _glowMs) return;
    final k = ms / _glowMs;
    final opacity = k < 0.12 ? k / 0.12 : (k > 0.8 ? (1 - k) / 0.2 : 1.0);
    final eased = Curves.easeInOutCubic.transform(k);
    final start = (-40 + 360 * eased) * math.pi / 180;

    // 内側の灯り(上の中央から)
    final bloom = math.sin(math.min(k / 0.3, 1) * math.pi / 2) * (1 - k);
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      box,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -1),
          radius: 1.4,
          colors: [
            (paper ? const Color(0xFFE89400) : _uniHalo).withValues(alpha: 0.26 * bloom),
            Colors.transparent,
          ],
          stops: const [0, 0.62],
        ).createShader(box),
    );
    canvas.restore();

    // 一周する光(扇の先が一番明るい)
    final colors = paper
        ? [
            Colors.transparent,
            Colors.transparent,
            const Color(0x80E89400),
            const Color(0xFFE08A00),
            const Color(0xFFF5A800),
            const Color(0xFFFFC21A),
            Colors.transparent,
          ]
        : [
            Colors.transparent,
            Colors.transparent,
            _uniHalo.withValues(alpha: 0.4),
            accent,
            accent,
            Colors.white,
            Colors.transparent,
          ];
    final stops = paper
        ? const [0.0, 0.625, 0.79, 0.894, 0.95, 0.983, 1.0]
        : const [0.0, 0.69, 0.83, 0.92, 0.94, 0.978, 1.0];
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = paper ? 3.5 : 1.5
      ..shader = SweepGradient(
        colors: [for (final c in colors) c.withValues(alpha: c.a * opacity)],
        stops: stops,
        transform: GradientRotation(start),
      ).createShader(box);
    if (paper) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2)
          ..shader = stroke.shader,
      );
    }
    canvas.drawRRect(rrect, stroke);
  }

  /// 送信ボタンがふわっと光る(ボタンのまわりに光が広がり、ボタンが明るい金に染まって戻る)。
  void _paintSend(Canvas canvas, Offset c) {
    if (ms > _sendMs) return;
    final k = ms / _sendMs;
    final peak = k < 0.16 ? k / 0.16 : (k < 0.45 ? 1 - (k - 0.16) / 0.29 * 0.35 : 0.65 * (1 - (k - 0.45) / 0.55));
    final glow = paper ? const Color(0xFFF59E0B) : const Color(0xFFFFB300);
    final lit = paper ? const Color(0xFFFFC233) : const Color(0xFFFFD45C);
    final scale = 1 + 0.14 * peak;
    canvas.drawCircle(
      c,
      18 * scale + 22,
      Paint()
        ..shader = RadialGradient(colors: [glow.withValues(alpha: 0.85 * peak), glow.withValues(alpha: 0)], stops: const [0.35, 1])
            .createShader(Rect.fromCircle(center: c, radius: 18 * scale + 22)),
    );
    canvas.drawCircle(c, 18 * scale, Paint()..color = lit.withValues(alpha: 0.5 * peak));
  }

  void _paintSparks(Canvas canvas, Offset origin) {
    for (final s in sparks) {
      final k = (ms - s.bornMs) / s.lifeMs;
      if (k < 0 || k >= 1) continue;
      final e = Curves.easeOutCubic.transform(math.min(k / 0.55, 1));
      final x = origin.dx + math.cos(s.angle) * s.distance * e;
      final y = origin.dy + math.sin(s.angle) * s.distance * e - 10 * k;
      final p = Offset(x, y);
      final fadeIn = math.min(k / 0.06, 1.0);
      final fadeOut = 1 - math.max(0.0, (k - 0.5) / 0.5);
      final tw = 0.8 + 0.2 * math.sin(s.twinkle + ms / 65);
      final a = (fadeIn * fadeOut * tw).clamp(0.0, 1.0);
      final pop = k < 0.12 ? 1 + (1 - k / 0.12) * 0.6 : 1.0;
      final r = s.size * pop * (0.8 + 0.45 * (1 - k));

      if (paper) {
        // 暖かい影を敷いて、その上に光を足す(影があるので光が際立つ)
        canvas.drawCircle(
          p,
          r * 11,
          Paint()
            ..shader = RadialGradient(
              colors: [
                _paperShade.withValues(alpha: 0.34 * a),
                _paperShade.withValues(alpha: 0.14 * a),
                _paperShade.withValues(alpha: 0),
              ],
              stops: const [0, 0.5, 1],
            ).createShader(Rect.fromCircle(center: p, radius: r * 11)),
        );
      }
      final halo = paper ? _paperHalo : _uniHalo;
      final core = paper ? _paperCore : _uniCore;
      canvas.drawCircle(
        p,
        r * 7,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [
              halo.withValues(alpha: (paper ? 1.0 : 0.6) * a),
              halo.withValues(alpha: (paper ? 0.6 : 0.2) * a),
              halo.withValues(alpha: 0),
            ],
            stops: const [0, 0.3, 1],
          ).createShader(Rect.fromCircle(center: p, radius: r * 7)),
      );
      canvas.drawCircle(p, r, Paint()..color = core.withValues(alpha: a));

      // 十字のきらめき
      final flare = r * (3.4 + 1.6 * math.sin(s.twinkle + ms / 85)) * a;
      final flarePaint = Paint()
        ..color = (paper ? _paperFlare : core).withValues(alpha: (paper ? 0.95 : 0.55) * a)
        ..strokeWidth = paper ? 1.3 : 0.8
        ..blendMode = BlendMode.plus;
      canvas.drawLine(p.translate(-flare, 0), p.translate(flare, 0), flarePaint);
      canvas.drawLine(p.translate(0, -flare), p.translate(0, flare), flarePaint);

      // まわりの星屑
      for (final d in s.dust) {
        final dp = Offset(
          x + math.cos(d.angle + k * 2) * d.radius * (0.5 + k),
          y + math.sin(d.angle + k * 2) * d.radius * (0.5 + k) + k * 5,
        );
        canvas.drawCircle(
          dp,
          d.size,
          Paint()
            ..color = halo.withValues(alpha: 0.7 * a * (1 - k))
            ..blendMode = BlendMode.plus,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_StarBurstPainter old) => old.ms != ms || old.paper != paper || old.sparks != sparks;
}
