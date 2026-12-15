// lib/presentation/widgets/ai_chat/chat_theme.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/core/services/recording_preferences.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/ai_chat/chat_world.dart';

/// チャットの色テーマの設定(webappの lib/chatTheme.ts と同じ)。端末ごとに覚える。
///   page  = 開いたページに合わせる(紙の画面ではライト、宇宙の画面ではダーク)
///   light = 常にライト(紙)
///   dark  = 常にダーク
enum ChatThemePref { page, light, dark }

/// 設定とページの世界から、実際に使う世界を決める。
ChatWorld resolveChatWorld(ChatThemePref pref, ChatWorld pageWorld) =>
    switch (pref) {
      ChatThemePref.light => ChatWorld.paper,
      ChatThemePref.dark => ChatWorld.universe,
      ChatThemePref.page => pageWorld,
    };

class ChatThemeController extends Notifier<ChatThemePref> {
  @override
  ChatThemePref build() {
    // 設定の保存先を初期化する前(テストなど)に読まれても、既定の「ページに合わせる」で動く
    String? saved;
    try {
      saved = RecordingPreferences().getChatTheme();
    } catch (_) {}
    return switch (saved) {
      'light' => ChatThemePref.light,
      'dark' => ChatThemePref.dark,
      _ => ChatThemePref.page,
    };
  }

  void set(ChatThemePref pref) {
    if (state == pref) return;
    state = pref;
    unawaited(
      Future(() async {
        try {
          await RecordingPreferences().setChatTheme(
            pref == ChatThemePref.page ? null : pref.name,
          );
        } catch (_) {
          // 保存できなくても、この起動の間は反映されている
        }
      }),
    );
  }
}

final chatThemeProvider = NotifierProvider<ChatThemeController, ChatThemePref>(
  ChatThemeController.new,
);

/// チャットの色(ページに合わせる / ライト / ダーク)の3択と説明。
/// チャット設定シートと、AccountのAIチャット設定ページで共通。色は置かれる場所の配色を受け取る。
class ChatThemePicker extends ConsumerWidget {
  const ChatThemePicker({
    super.key,
    required this.textColor,
    required this.mutedColor,
    required this.borderColor,
    required this.accentColor,
  });

  final Color textColor;
  final Color mutedColor;
  final Color borderColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final pref = ref.watch(chatThemeProvider);
    final options = <(ChatThemePref, IconData, String)>[
      (ChatThemePref.page, Icons.contrast_rounded, l.chatThemePage),
      (ChatThemePref.light, Icons.light_mode_rounded, l.chatThemeLight),
      (ChatThemePref.dark, Icons.dark_mode_rounded, l.chatThemeDark),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _Option(
                  icon: options[i].$2,
                  label: options[i].$3,
                  selected: pref == options[i].$1,
                  textColor: textColor,
                  mutedColor: mutedColor,
                  borderColor: borderColor,
                  accentColor: accentColor,
                  onTap: () =>
                      ref.read(chatThemeProvider.notifier).set(options[i].$1),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l.chatThemeNote,
          style: TextStyle(color: mutedColor, fontSize: 12, height: 1.5),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.label,
    required this.selected,
    required this.textColor,
    required this.mutedColor,
    required this.borderColor,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color textColor;
  final Color mutedColor;
  final Color borderColor;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? textColor : mutedColor;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? accentColor : borderColor),
            color: selected ? accentColor.withValues(alpha: .1) : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
