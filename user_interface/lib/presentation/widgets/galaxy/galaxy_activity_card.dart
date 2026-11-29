// lib/presentation/widgets/galaxy/galaxy_activity_card.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_activity_stats_repository.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_reload_button.dart';

/// 数字の見た目(銀河ページのカードと詳細シートで同じにする)。
const galaxyStatsMuted = Color(0xFF93A0B5);
const galaxyStatsBlue = Color(0xFF7AA2FF);
const galaxyStatsLine = Color(0x334FA8FF);

TextStyle galaxyNumberStyle(double size) => TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: Colors.white,
      height: 1.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

String galaxyFormatCount(BuildContext context, num value) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).toString()).format(value);

/// 時間は小数1桁まで(21.5 など。10.0 は 10)。
String galaxyFormatHours(BuildContext context, double hours) =>
    NumberFormat('#,##0.#', Localizations.localeOf(context).toString()).format(hours);

/// 銀河ページ下部の「これまでの活動」カード。データのある項目だけを並べる
/// (日記・星座・星雲は、機能ができたら [_items] に1項目足す)。
class GalaxyActivityCard extends StatelessWidget {
  const GalaxyActivityCard({super.key, required this.stats, required this.onMore});

  final GalaxyActivityStats stats;
  final VoidCallback onMore;

  List<_Item> _items(BuildContext context, AppLocalizations l10n) => [
        _Item(
          name: l10n.galaxyStatLectures,
          value: galaxyFormatCount(context, stats.lectureCount),
          unit: l10n.galaxyUnitLectures,
          sub: '${galaxyFormatHours(context, stats.lectureHours)} ${l10n.galaxyUnitHours}',
        ),
        _Item(
          name: l10n.galaxyStatChat,
          value: galaxyFormatCount(context, stats.chatMessageCount),
          unit: l10n.galaxyUnitMessages,
          sub: l10n.galaxyStatChatNote,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = _items(context, l10n);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: const Color(0xA80A0E1A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: galaxyStatsLine),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.galaxyActivityTitle,
                    style: const TextStyle(fontSize: 12, letterSpacing: 1, color: galaxyStatsMuted),
                  ),
                  const Spacer(),
                  const GalaxyReloadButton(),
                  InkWell(
                    onTap: onMore,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l10n.galaxyActivityMore, style: const TextStyle(fontSize: 12, color: galaxyStatsBlue)),
                          const Icon(Icons.chevron_right_rounded, size: 16, color: galaxyStatsBlue),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0)
                        Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          color: const Color(0x14FFFFFF),
                        ),
                      Expanded(child: _ItemView(item: items[i])),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item {
  const _Item({required this.name, required this.value, required this.unit, required this.sub});
  final String name;
  final String value;
  final String unit;
  final String sub;
}

class _ItemView extends StatelessWidget {
  const _ItemView({required this.item});
  final _Item item;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(item.name, style: const TextStyle(fontSize: 12, color: galaxyStatsMuted)),
        Text.rich(
          TextSpan(
            text: item.value,
            style: galaxyNumberStyle(24),
            children: [
              TextSpan(
                text: ' ${item.unit}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: galaxyStatsMuted),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          item.sub,
          style: const TextStyle(fontSize: 12, color: galaxyStatsMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
