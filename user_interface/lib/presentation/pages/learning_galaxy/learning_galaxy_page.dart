// lib/presentation/pages/learning_galaxy/learning_galaxy_page.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/app/routes.dart';
import 'package:lefture/application/auth/auth_provider.dart';
import 'package:lefture/application/galaxy/galaxy_activity_stats_provider.dart';
import 'package:lefture/application/galaxy/galaxy_growth.dart';
import 'package:lefture/application/galaxy/galaxy_star_count_provider.dart';
import 'package:lefture/application/galaxy/galaxy_state_provider.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_activity_stats_repository.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/pages/learning_galaxy/galaxy_lab_page.dart' show kGalaxyPageEnabled;
import 'package:lefture/presentation/themes/app_colors.dart';
import 'package:lefture/presentation/widgets/galaxy_space/galaxy_space_view.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_engine.dart' show WarpPoint;
import 'package:lefture/presentation/widgets/galaxy/galaxy_activity_card.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_stats_sheet.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_view.dart';

/// 銀河ページ。全面の銀河(回して眺めるだけ。自動回転・カメラのリセットは置かない)の上に、
/// 上部: 銀河のタイトルと集めた星の数 / 下部: 「これまでの活動」(授業・チャット)を重ねる。
/// 「くわしく」で Stats 詳細のシートが開く。日記・星座・星雲は、機能ができたら項目を足す。
/// 右上の「...」メニューで自動回転のON/OFF。パラメーター調整・成長プレビューは開発ビルド専用の GalaxyLabPage(同じメニューから入る)。
class LearningGalaxyPage extends HookConsumerWidget {
  const LearningGalaxyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final showOverlay = useState(false);
    // 星空View(銀河ページの上に重ねて出す。計画 07 の 5)。入っている間は、ワープを始めたときの銀河の星を持つ
    final space = useState<List<WarpPoint>?>(null);
    final inSpace = space.value != null;
    final galaxyKey = useMemoized(GlobalKey<GalaxyViewState>.new);
    // ズームの上限に対する様子(nearMax: 「星空へ」を出す、over: 上限を越えて広げた量 0〜1)
    final zoomInfo = useState<(bool, double)>((false, 0));
    void enterSpace() {
      if (space.value != null) return;
      space.value = galaxyKey.currentState?.warpSnapshot() ?? const [];
    }

    void exitedSpace() {
      space.value = null;
      zoomInfo.value = (false, 0);
      galaxyKey.currentState?.settleAfterReturn();
    }
    final earned = ref.watch(galaxyStarCountProvider);
    final userId = ref.watch(currentUserProvider)?.id;
    final stats = ref.watch(galaxyActivityStatsProvider);
    // カメラは毎フレーム変わるので、自動回転のON/OFFだけを見る
    final autoRotate = ref.watch(galaxyStateProvider.select((s) => s.autoRotate));

    // Homeと同じ見た目の銀河(集めた星の数で育つ。まだ数が分からないあいだは既定の銀河)
    // 数がまだ分からないあいだは、銀河を出さない(規定の大きな銀河を一瞬出して、本当の銀河に変わる動きを避ける)
    final look = galaxyLookForEarnedStars(earned ?? 0);
    final config = look.toConfig(seed: galaxySeedForUser(userId)).copyWith(stableGrowth: true);

    // カメラはHomeの状態をそのまま引き継ぎ、出るときに元の倍率に戻す。
    // 開いたらすぐ、Statsの内容(集めた星・授業・チャット)をすべて取りに行く。取れなければ今の値のまま、
    // 取れたらその場で書き換える(保存した値を先に出しているので、画面は大きく変わらない)。
    useEffect(() {
      final notifier = ref.read(galaxyStateProvider.notifier);
      final zoomOnEnter = ref.read(galaxyStateProvider).zoom;
      Future.microtask(() => ref.read(galaxyActivityStatsProvider.notifier).reloadAll());
      return () => Future.microtask(() => notifier.setZoom(zoomOnEnter));
    }, const []);

    useEffect(() {
      // 画面遷移完了後にオーバーレイをフェードイン
      Future.delayed(const Duration(milliseconds: 300), () => showOverlay.value = true);
      return null;
    }, const []);

    return Scaffold(
      backgroundColor: AppColors.universe.voidBackground,
      body: Stack(
        children: [
          // 全面の銀河(自動回転はしない。ドラッグで回し、ピンチで寄る)
          Positioned.fill(
            child: Hero(
              tag: 'galaxy',
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 600),
                opacity: earned == null ? 0.0 : 1.0,
                child: GalaxyView(
                  key: galaxyKey,
                  onZoomInfo: kSpaceViewEnabled ? (nearMax, over) => zoomInfo.value = (nearMax, over) : null,
                  onWarpRequest: kSpaceViewEnabled ? enterSpace : null,
                  config: config,
                  glowScale: look.glow,
                  starScale: look.starScale,
                  minZoom: defaultGalaxyZoomRule.minZoomFor(look.radius),
                  maxZoom: defaultGalaxyZoomRule.maxZoomFor(look.radius),
                ),
              ),
            ),
          ),

          // 上部: 戻るボタン・タイトル・集めた星の数
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: !showOverlay.value || inSpace,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 400),
                opacity: showOverlay.value && !inSpace ? 1.0 : 0.0,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xC7050710), Color(0x00050710)],
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _CircleButton(
                            icon: Icons.arrow_back_ios_new_rounded,
                            onTap: () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              } else {
                                context.pop();
                              }
                            },
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.galaxyPageTitle,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 1.6,
                                      color: galaxyStatsMuted,
                                    ),
                                  ),
                                  Text.rich(
                                    TextSpan(
                                      text: earned == null ? '–' : galaxyFormatCount(context, earned),
                                      style: galaxyNumberStyle(40),
                                      children: [
                                        TextSpan(
                                          text: ' ${l10n.galaxyPageStarsUnit}',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFFFFB300),
                                          ),
                                        ),
                                      ],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          _MoreMenu(
                            autoRotate: autoRotate,
                            onToggleAutoRotate: () => ref.read(galaxyStateProvider.notifier).toggleAutoRotate(),
                            onOpenLab: kGalaxyPageEnabled ? () => context.push(AppRoutes.galaxyLab) : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 下部: これまでの活動(取れたときだけ出す)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                offset: showOverlay.value && stats != null ? Offset.zero : const Offset(0, 0.2),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 400),
                  opacity: showOverlay.value && stats != null && !inSpace ? 1.0 : 0.0,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: stats == null
                        ? const SizedBox(height: 0)
                        : GalaxyActivityCard(
                            stats: stats,
                            onMore: () => _openDetails(context, stats),
                          ),
                  ),
                ),
              ),
            ),
          ),

          // ズームの上限を越えて広げている間、縁がうっすら青白く光る(「この先がある」)
          if (!inSpace && zoomInfo.value.$2 > 0)
            Positioned.fill(
              child: IgnorePointer(child: Opacity(opacity: zoomInfo.value.$2.clamp(0.0, 1.0), child: const WarpEdgeGlow())),
            ),

          // 「星空へ」: ズームが上限の80%を越えたら出る
          if (kSpaceViewEnabled && !inSpace)
            Positioned(
              left: 0,
              right: 0,
              bottom: 152,
              child: SafeArea(
                top: false,
                child: Center(
                  child: IgnorePointer(
                    ignoring: !zoomInfo.value.$1,
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.ease,
                      offset: zoomInfo.value.$1 ? Offset.zero : const Offset(0, 0.2),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 300),
                        opacity: zoomInfo.value.$1 ? 1 : 0,
                        child: _ToSpaceButton(label: l10n.spaceToSpace, onTap: enterSpace),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // 星空View(図鑑・詳細カードができるまでは開発ビルドだけ)
          if (space.value case final points?)
            Positioned.fill(
              child: GalaxySpaceView(warpPoints: points, onExited: exitedSpace),
            ),
        ],
      ),
    );
  }

  void _openDetails(BuildContext context, GalaxyActivityStats stats) {
    showGalaxyStatsSheet(context, stats: stats);
  }
}

/// 星空View を出すか。2026-12-15 に実機で確かめて、本番ビルドでも出すようにした(それまでは開発ビルドだけ)。
/// 止めたいときは false にする(銀河ページのズームしすぎ・「星空へ」ボタンからの入口ごと消える)
const bool kSpaceViewEnabled = true;

/// 「星空へ」(Web の .galaxy-to-space と同じ見た目)
class _ToSpaceButton extends StatelessWidget {
  const _ToSpaceButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Material(
          color: const Color(0xBF1E285A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
            side: const BorderSide(color: Color(0x80A0BEFF)),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 10),
              child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14.5, letterSpacing: 0.9)),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0x990A0E1A),
            shape: BoxShape.circle,
            border: Border.all(color: galaxyStatsLine),
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            icon: Icon(icon, color: Colors.white, size: 18),
            onPressed: onTap,
          ),
        ),
      ),
    );
  }
}

enum _MenuAction { autoRotate, lab }

/// 右上の「...」メニュー。自動回転のON/OFF(Homeの銀河と共有している設定)。開発ビルドだけ、銀河の実験室への入口も出る。
class _MoreMenu extends StatelessWidget {
  const _MoreMenu({required this.autoRotate, required this.onToggleAutoRotate, this.onOpenLab});

  final bool autoRotate;
  final VoidCallback onToggleAutoRotate;
  final VoidCallback? onOpenLab;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0x990A0E1A),
            shape: BoxShape.circle,
            border: Border.all(color: galaxyStatsLine),
          ),
          child: PopupMenuButton<_MenuAction>(
            tooltip: l10n.galaxyMenuTooltip,
            padding: EdgeInsets.zero,
            color: const Color(0xFF151A2C),
            icon: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 22),
            onSelected: (action) {
              switch (action) {
                case _MenuAction.autoRotate:
                  onToggleAutoRotate();
                case _MenuAction.lab:
                  onOpenLab?.call();
              }
            },
            itemBuilder: (_) => [
              CheckedPopupMenuItem<_MenuAction>(
                value: _MenuAction.autoRotate,
                checked: autoRotate,
                child: Text(l10n.galaxyMenuAutoRotate, style: const TextStyle(color: Colors.white)),
              ),
              if (onOpenLab != null)
                PopupMenuItem<_MenuAction>(
                  value: _MenuAction.lab,
                  child: Text(l10n.galaxyMenuLab, style: const TextStyle(color: Colors.white)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
