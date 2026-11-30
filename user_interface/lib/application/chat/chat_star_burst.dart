// lib/application/chat/chat_star_burst.dart
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// チャットで星が生まれた合図(入力欄の「星の誕生エフェクト」を1回流す)。
@immutable
class ChatStarBurst {
  const ChatStarBurst({required this.seq, required this.count});

  /// 合図ごとに増える番号(同じ数が続けて来ても、毎回流すため)。
  final int seq;

  /// 生まれた星の数(跳ねる光の粒の数)。
  final int count;
}

final chatStarBurstProvider = NotifierProvider<ChatStarBurstNotifier, ChatStarBurst?>(
  ChatStarBurstNotifier.new,
);

class ChatStarBurstNotifier extends Notifier<ChatStarBurst?> {
  var _seq = 0;

  @override
  ChatStarBurst? build() => null;

  void fire(int count) {
    if (count <= 0) return;
    state = ChatStarBurst(seq: ++_seq, count: count);
  }
}
