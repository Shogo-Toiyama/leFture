// lib/presentation/widgets/galaxy_space/galaxy_space_view.dart
//
// 星空View(Web の webapp/src/components/space/SpaceView.tsx に当たるもの。計画 07 の 5)。
// 銀河ページの上に重ねて出す。銀河の星が放射状の線になって流れ、星空になって止まる(ワープ)。
// 戻るとき(左上の「銀河へ戻る」・端でさらに引く・戻る操作)は逆ワープで銀河ページが現れる。
// 図鑑(スマホ = 下のシート、幅 1024px 以上 = 右のパネル)と詳細カードは space_panels.dart。

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/app/routes.dart';
import 'package:lefture/application/galaxy/galaxy_space_provider.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_space_repository.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/ai_chat/ai_chat_sheet.dart';
import 'package:lefture/presentation/widgets/ai_chat/chat_world.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_engine.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_panels.dart';

class GalaxySpaceView extends ConsumerStatefulWidget {
  const GalaxySpaceView({super.key, required this.warpPoints, required this.onExited});

  /// ワープを始めたときの銀河の星(銀河ページで描いていた位置)
  final List<WarpPoint> warpPoints;

  /// 逆ワープが終わった(銀河ページに戻る)
  final VoidCallback onExited;

  @override
  ConsumerState<GalaxySpaceView> createState() => _GalaxySpaceViewState();
}

/// 幅がこれ以上なら図鑑を右のパネルにする(Web と同じ)
const double _wideMin = 1024;
const double _sidePanelW = 360;

class _GalaxySpaceViewState extends ConsumerState<GalaxySpaceView> with SingleTickerProviderStateMixin {
  late final SpaceEngine _engine;
  late final Ticker _ticker;
  final _topKey = GlobalKey();
  final _rootKey = GlobalKey();
  final _indexKey = GlobalKey();
  final _cardKey = GlobalKey();
  GalaxySpaceData? _shown;
  Map<String, GalaxyStar> _starsById = const {};
  bool _entered = false;
  bool _leaving = false;

  String? _selectedId;
  String? _selectedGroupId;
  SpaceTab _tab = SpaceTab.star;
  SpaceSheet _sheet = SpaceSheet.peek;
  double? _dragH;
  bool _collapsed = false;
  bool _wide = false;
  bool _cardOpen = false;

  @override
  void initState() {
    super.initState();
    _engine =
        SpaceEngine(
            onSelect: _onSkySelect,
            onRequestExit: _exit,
            onEntered: () {
              if (mounted) setState(() => _entered = true);
            },
            onExited: () => widget.onExited(),
          )
          ..viewRect = _viewRect
          ..blockedRects = _blockedRects
          ..warpIn(widget.warpPoints);
    _ticker = createTicker((d) {
      _measure();
      _engine.tick(d);
    })..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _engine.reduced = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _engine.dispose();
    super.dispose();
  }

  /// 逆ワープを始める(星空になってからだけ)
  void _exit() {
    if (_leaving || !_engine.isSpace) return;
    setState(() {
      _leaving = true;
      _selectedId = null;
      _cardOpen = false;
      _selectedGroupId = null;
    });
    _engine.warpOut();
  }

  /// 星空で星を押した(何も無い所なら選択を外す)
  void _onSkySelect(String? id) {
    if (!mounted) return;
    if (id == null) _engine.selectGroup(null, fly: false);
    setState(() {
      _selectedId = id;
      _cardOpen = false;
      _selectedGroupId = null;
      if (id != null && !_wide) _sheet = SpaceSheet.peek;
    });
  }

  /// カードが出て図鑑が動いた後の見える所の真ん中へ飛ぶ(次のフレームの後で測ってから)
  void _afterLayout(VoidCallback fly) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measure();
      fly();
    });
  }

  void _selectStar(String id) {
    _engine.select(id, fly: false);
    _afterLayout(() => _engine.select(id));
    setState(() {
      _selectedId = id;
      _cardOpen = false;
      _selectedGroupId = null;
      if (!_wide) _sheet = SpaceSheet.peek;
    });
  }

  void _selectGroup(String id) {
    _engine.selectGroup(id, fly: false);
    _afterLayout(() => _engine.selectGroup(id));
    setState(() {
      _selectedGroupId = id;
      _selectedId = null;
      _cardOpen = false;
      if (!_wide) _sheet = SpaceSheet.peek;
    });
  }

  void _closeCard() {
    _engine.select(null, fly: false);
    _engine.selectGroup(null, fly: false);
    setState(() {
      _selectedId = null;
      _cardOpen = false;
      _selectedGroupId = null;
    });
  }

  Future<void> _openSource(GalaxyStar star) async {
    final id = star.sourceId;
    if (id == null) return;
    if (star.source == 'lecture') {
      final courseId = await ref.read(galaxySpaceRepositoryProvider).courseIdOfLecture(id);
      if (!mounted || courseId == null) return;
      context.push('${AppRoutes.coursesRootPath}/c/$courseId/v/$id');
    } else {
      await showAiChatSheet(context, world: ChatWorld.universe, threadId: id);
    }
  }

  Rect? _boxOf(GlobalKey key) {
    final root = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (root == null || box == null || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero, ancestor: root) & box.size;
  }

  Rect _view = Rect.zero;
  List<Rect> _blocked = const [];

  /// 図鑑・カード・見出しの場所を測っておく。毎フレームの最初(前のフレームの組み立てが片付いた後)に測る。
  /// 描く最中に測ると、消えたばかりのカードの古い要素に触ってしまうため
  void _measure() {
    _view = _measureView();
    _blocked = [
      for (final k in [_topKey, _indexKey, _cardKey]) ?_boxOf(k),
    ];
  }

  /// 星空として見える所(図鑑とカードを除いた所)。選んだ星はこの真ん中へ飛ぶ
  Rect _viewRect() => _view.isEmpty ? Offset.zero & (_rootKey.currentContext?.size ?? Size.zero) : _view;

  List<Rect> _blockedRects() => _blocked;

  Rect _measureView() {
    final root = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    if (root == null || !root.hasSize) return Rect.zero;
    var r = Offset.zero & root.size;
    final index = _boxOf(_indexKey);
    final card = _boxOf(_cardKey);
    if (_wide) {
      if (index != null && !_collapsed) r = Rect.fromLTRB(r.left, r.top, index.left, r.bottom);
      if (card != null) r = Rect.fromLTRB(card.right + 8, r.top, r.right, r.bottom);
    } else {
      if (index != null) r = Rect.fromLTRB(r.left, r.top, r.right, index.top);
      if (card != null) r = Rect.fromLTRB(r.left, r.top, r.right, card.top - 8);
    }
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(galaxySpaceProvider);
    final value = data.value;
    if (value != null && !identical(value, _shown)) {
      _shown = value;
      _starsById = {for (final s in value.stars) s.id: s};
      _engine.setStars(value.stars, value.groups);
    }
    final showUi = _entered && !_leaving;
    final message = !showUi
        ? null
        : switch (data) {
            _ when value != null && value.stars.isEmpty => l10n.spaceEmpty,
            _ when value != null => null,
            AsyncError() => l10n.spaceLoadError,
            _ => l10n.spaceLoading,
          };

    final groups = value?.groups ?? const <GalaxyGroup>[];
    final constellations = groups.where((g) => g.kind == GalaxyGroupKind.constellation).toList();
    final nebulae = groups.where((g) => g.kind == GalaxyGroupKind.nebula).toList();
    final star = _selectedId == null ? null : _starsById[_selectedId];
    GalaxyGroup? group;
    for (final g in groups) {
      if (g.id == _selectedGroupId) group = g;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (star != null || group != null) {
          _closeCard();
        } else {
          _exit();
        }
      },
      // 背景は SpaceEngine が描く(ワープの間は下の銀河ページが透けて見える)。
      // Material は文字の既定の書式のため(これが無いと見出しの文字が既定外の書式になる)
      child: Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(
          builder: (context, box) {
            _wide = box.maxWidth >= _wideMin;
            final pad = MediaQuery.paddingOf(context);
            final sheetH = _dragH ?? SpaceIndex.sheetHeight(_sheet, box.maxHeight) + (_sheet == SpaceSheet.peek ? pad.bottom : 0);

            Widget? card;
            if (star != null) {
              card = StarDetailCard(
                engine: _engine,
                star: star,
                groups: [
                  for (final g in groups)
                    if (g.members.any((m) => m.starId == star.id)) g,
                ],
                onClose: _closeCard,
                onOpenGroup: (g) {
                  setState(() => _tab = g.kind == GalaxyGroupKind.constellation ? SpaceTab.constellation : SpaceTab.nebula);
                  _selectGroup(g.id);
                },
                onOpenSource: () => _openSource(star),
                compact: !_wide,
                onExpandChanged: (open) {
                  setState(() => _cardOpen = open);
                  // カードの高さが変わり終わってから、見える所の真ん中へ星を戻す
                  Future<void>.delayed(const Duration(milliseconds: 240), () {
                    if (!mounted || _selectedId != star.id) return;
                    _measure();
                    _engine.select(star.id);
                  });
                },
              );
            } else if (group != null) {
              card = GroupDetailCard(
                engine: _engine,
                group: group,
                starsById: _starsById,
                onClose: _closeCard,
                onOpenStar: _selectStar,
                compact: !_wide,
                onExpandChanged: (open) {
                  setState(() => _cardOpen = open);
                  final id = group!.id;
                  Future<void>.delayed(const Duration(milliseconds: 240), () {
                    if (!mounted || _selectedGroupId != id) return;
                    _measure();
                    _engine.selectGroup(id);
                  });
                },
              );
            }
            // スマホでは、図鑑を広げている間はカードを隠す
            final showCard = card != null && showUi && (_wide || _sheet == SpaceSheet.peek) && _dragH == null;

            final index = SpaceIndexDrag(
              parentHeight: box.maxHeight,
              onDrag: (h) => setState(() => _dragH = h),
              child: SpaceIndex(
                engine: _engine,
                stars: value?.stars,
                loadError: data is AsyncError,
                constellations: constellations,
                nebulae: nebulae,
                tab: _tab,
                onTab: (t) => setState(() => _tab = t),
                selectedId: _selectedId,
                selectedGroupId: _selectedGroupId,
                onSelectStar: _selectStar,
                onSelectGroup: _selectGroup,
                wide: _wide,
                sheet: _sheet,
                onSheet: (s) => setState(() => _sheet = s),
                collapsed: _collapsed,
                onToggleCollapsed: () => setState(() => _collapsed = !_collapsed),
              ),
            );

            return Stack(
              key: _rootKey,
              children: [
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _engine.pointerDown,
                    onPointerMove: _engine.pointerMove,
                    onPointerUp: _engine.pointerUp,
                    onPointerCancel: _engine.pointerUp,
                    onPointerSignal: _engine.pointerSignal,
                    onPointerPanZoomStart: _engine.panZoomStart,
                    onPointerPanZoomUpdate: _engine.panZoomUpdate,
                    child: CustomPaint(painter: _SpacePainter(_engine), size: Size.infinite),
                  ),
                ),
                // 端でさらに引いている間、縁がうっすら青白く光る(「この先で銀河へ戻る」)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: _engine,
                      builder: (_, _) => Opacity(opacity: (_engine.overExit * 0.7).clamp(0.0, 1.0), child: const WarpEdgeGlow()),
                    ),
                  ),
                ),
                if (message != null && value != null)
                  Center(
                    child: Text(message, style: const TextStyle(color: Color(0xCCDDE4FF), fontSize: 14)),
                  ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: _Fade(
                    show: showUi,
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 0, 0),
                        child: SpaceTopBar(
                          key: _topKey,
                          stars: value?.stars,
                          back: _BackButton(label: l10n.spaceBackToGalaxy, onTap: _exit),
                        ),
                      ),
                    ),
                  ),
                ),
                // 図鑑
                if (_wide)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    top: 0,
                    bottom: 0,
                    right: _collapsed ? -_sidePanelW : 0,
                    width: _sidePanelW,
                    child: _Fade(
                      show: showUi,
                      child: SafeArea(
                        left: false,
                        child: KeyedSubtree(key: _indexKey, child: index),
                      ),
                    ),
                  )
                else
                  AnimatedPositioned(
                    duration: _dragH == null ? const Duration(milliseconds: 260) : Duration.zero,
                    curve: Curves.easeOutCubic,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: sheetH,
                    child: _Fade(
                      show: showUi,
                      child: KeyedSubtree(key: _indexKey, child: index),
                    ),
                  ),
                // 詳細カード
                if (showCard)
                  if (_wide)
                    Positioned(
                      left: 16,
                      top: pad.top + 76,
                      width: 360,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: box.maxHeight - pad.top - 96),
                        child: KeyedSubtree(key: _cardKey, child: card),
                      ),
                    )
                  else
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: sheetH + 10,
                      child: ConstrainedBox(
                        // 広げたカードは見出しの下まで使える
                        constraints: BoxConstraints(
                          maxHeight: _cardOpen ? box.maxHeight - sheetH - pad.top - 86 : (box.maxHeight - sheetH) * 0.55,
                        ),
                        child: KeyedSubtree(key: _cardKey, child: card),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Fade extends StatelessWidget {
  const _Fade({required this.show, required this.child});
  final bool show;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !show,
    child: AnimatedOpacity(duration: const Duration(milliseconds: 300), opacity: show ? 1 : 0, child: child),
  );
}

/// 画面の縁の青白い光(Web の .galaxy-warp-edge / .space-edge の inset の影と同じ見え方)。不透明度は使う側で決める
class WarpEdgeGlow extends StatelessWidget {
  const WarpEdgeGlow({super.key});

  @override
  Widget build(BuildContext context) => const CustomPaint(painter: _EdgeGlowPainter(), size: Size.infinite);
}

class _EdgeGlowPainter extends CustomPainter {
  const _EdgeGlowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    // CSS: inset 0 0 90px 30px rgba(140,190,255,0.55), inset 0 0 18px 4px rgba(210,230,255,0.5)
    // 縁に沿った太い線をぼかす(線の内側半分が、広がり(spread)の分)。ぼかしの sigma は CSS のぼかし半径の半分
    for (final (color, spread, blur) in const [(Color(0x8C8CBEFF), 30.0, 90.0), (Color(0x80D2E6FF), 4.0, 18.0)]) {
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = spread * 2
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
      );
    }
  }

  @override
  bool shouldRepaint(_EdgeGlowPainter old) => false;
}

class _SpacePainter extends CustomPainter {
  _SpacePainter(this.engine) : super(repaint: engine);
  final SpaceEngine engine;

  @override
  void paint(Canvas canvas, Size size) => engine.paint(canvas, size);

  @override
  bool shouldRepaint(_SpacePainter old) => old.engine != engine;
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: const Color(0x990A0E1A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0x33FFFFFF)),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 16, 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
