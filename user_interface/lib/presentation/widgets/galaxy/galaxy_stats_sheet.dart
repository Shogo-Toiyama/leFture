// lib/presentation/widgets/galaxy/galaxy_stats_sheet.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/galaxy/galaxy_activity_stats_provider.dart';
import 'package:lefture/application/galaxy/galaxy_star_count_provider.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_activity_stats_repository.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_activity_card.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_reload_button.dart';

/// 銀河ページの「くわしく」で開く Stats 詳細。数字を、星・講義・チャットの区切りで並べる。
/// 日記・星座・星雲は、機能ができたらその区切りを足す。
Future<void> showGalaxyStatsSheet(BuildContext context, {required GalaxyActivityStats stats}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0D1222),
    barrierColor: const Color(0x80020409),
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.82),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => GalaxyStatsSheet(initialStats: stats),
  );
}

class GalaxyStatsSheet extends ConsumerWidget {
  const GalaxyStatsSheet({super.key, required this.initialStats});

  /// 開いたときの値。取り直したら、最新の値(galaxyActivityStatsProvider)に変わる。
  final GalaxyActivityStats initialStats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final stats = ref.watch(galaxyActivityStatsProvider) ?? initialStats;
    final earned = ref.watch(galaxyStarCountProvider);
    final bySource = ref.watch(galaxyStarBySourceProvider);
    String stars(int n) => '${galaxyFormatCount(context, n)} ${l10n.galaxyUnitStars}';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: const Color(0xFF2C3354), borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.galaxyStatsTitle, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const GalaxyReloadButton(),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(foregroundColor: galaxyStatsMuted),
                      child: Text(l10n.galaxyStatsClose),
                    ),
                  ],
                ),
              ],
            ),
            _Section(title: l10n.galaxyStatsSectionStars, rows: [
              if (earned != null) _Row(l10n.galaxyStatsEarned, stars(earned)),
              if (bySource != null) ...[
                _Row(l10n.galaxyStatsFromLectures, stars(bySource['lecture'] ?? 0)),
                _Row(l10n.galaxyStatsFromChat, stars(bySource['chat'] ?? 0)),
              ],
            ]),
            _Section(
              title: l10n.galaxyStatsSectionLectures,
              rows: [
                _Row(l10n.galaxyStatsLectureCount, '${galaxyFormatCount(context, stats.lectureCount)} ${l10n.galaxyUnitLectures}'),
                _Row(l10n.galaxyStatsLectureHours,
                    '${galaxyFormatHours(context, stats.lectureHours)} ${l10n.galaxyUnitHours}'),
              ],
              hint: l10n.galaxyStatsHoursHint,
            ),
            _Section(title: l10n.galaxyStatsSectionChat, rows: [
              _Row(l10n.galaxyStatsMessages, '${galaxyFormatCount(context, stats.chatMessageCount)} ${l10n.galaxyUnitMessages}'),
            ]),
          ],
        ),
      ),
    );
  }
}

class _Row {
  const _Row(this.label, this.value);
  final String label;
  final String value;
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows, this.hint});

  final String title;
  final List<_Row> rows;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, letterSpacing: 1.2, color: galaxyStatsMuted)),
          const SizedBox(height: 4),
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: Color(0x12FFFFFF))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(rows[i].label, style: const TextStyle(fontSize: 14, color: Colors.white))),
                  const SizedBox(width: 12),
                  Text(rows[i].value, style: galaxyNumberStyle(16)),
                ],
              ),
            ),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(hint!, style: const TextStyle(fontSize: 12, color: galaxyStatsMuted)),
            ),
        ],
      ),
    );
  }
}
