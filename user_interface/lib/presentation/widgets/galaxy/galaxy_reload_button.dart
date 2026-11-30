// lib/presentation/widgets/galaxy/galaxy_reload_button.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/galaxy/galaxy_activity_stats_provider.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/galaxy/galaxy_activity_card.dart';

/// 銀河ページの Stats(集めた星・授業・チャット)を、サーバーから取り直すボタン。
/// 取っているあいだは回る。取り直しは、ほかの再読み込み(Homeの引っ張って更新)と同じ [GalaxyActivityStatsNotifier.reloadAll]。
class GalaxyReloadButton extends ConsumerStatefulWidget {
  const GalaxyReloadButton({super.key});

  @override
  ConsumerState<GalaxyReloadButton> createState() => _GalaxyReloadButtonState();
}

class _GalaxyReloadButtonState extends ConsumerState<GalaxyReloadButton> {
  bool _reloading = false;

  Future<void> _reload() async {
    if (_reloading) return;
    setState(() => _reloading = true);
    try {
      await ref.read(galaxyActivityStatsProvider.notifier).reloadAll();
    } finally {
      if (mounted) setState(() => _reloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        padding: EdgeInsets.zero,
        tooltip: AppLocalizations.of(context).galaxyReloadTooltip,
        onPressed: _reloading ? null : _reload,
        icon: _reloading
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: galaxyStatsBlue),
              )
            : const Icon(Icons.refresh_rounded, size: 18, color: galaxyStatsBlue),
      ),
    );
  }
}
