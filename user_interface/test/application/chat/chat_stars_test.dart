// Learning Galaxy: チャットで星が生まれたとき(stars イベント)と、done で送信を解放する動きのテスト。
import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/chat/chat_conversation.dart';
import 'package:lefture/application/chat/chat_star_burst.dart';
import 'package:lefture/application/galaxy/galaxy_star_count_provider.dart';
import 'package:lefture/domain/entities/chat.dart';
import 'package:lefture/infrastructure/chat/chat_repository.dart';
import 'package:lefture/infrastructure/local_db/app_database.dart';
import 'package:lefture/infrastructure/local_db/repositories/chat_cache_drift.dart';

import 'fake_chat_repository.dart';

const _meta = ChatMetaEvent(threadId: 'T1', userMessageId: 'U1', assistantMessageId: 'A1');
const _done = ChatDoneEvent(status: ChatMessageStatus.complete, creditsCharged: 0.1);

Future<void> _pump() => Future<void>.delayed(const Duration(milliseconds: 20));

/// サーバーにもローカルDBにも触らない、集めた星の数の偽物。
class _FakeGalaxyCount extends GalaxyStarCountNotifier {
  int added = 0;

  @override
  int? build() => 10;

  @override
  void addBorn(int count) {
    added += count;
    state = (state ?? 0) + count;
  }

  @override
  Future<void> refresh() async {}
}

void main() {
  late FakeChatRepository repo;
  late AppDatabase db;
  late ProviderContainer container;

  ChatConversationState read() => container.read(chatConversationProvider);
  ChatConversation notifier() => container.read(chatConversationProvider.notifier);

  setUp(() {
    repo = FakeChatRepository();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        chatRepositoryProvider.overrideWithValue(repo),
        chatCacheDriftProvider.overrideWithValue(ChatCacheDrift(db)),
        galaxyStarCountProvider.overrideWith(_FakeGalaxyCount.new),
      ],
    );
    container.read(chatConversationProvider);
  });

  tearDown(() async {
    await notifier().settle();
    container.dispose();
    await db.close();
  });

  test('done で次を送れるようになり、後から届く stars で回答に星の数が入り、エフェクトと銀河に知らせる', () async {
    final sent = notifier().send('今アプリ作ってて、新しい機能作ってるの！');
    await _pump();
    repo.controller.add(_meta);
    repo.controller.add(const ChatDeltaEvent('いいね！'));
    repo.controller.add(_done);
    await _pump();

    // ストリームはまだ開いている(星を待っている)が、もう送れる
    expect(read().sending, isFalse);
    expect(read().messages.last.message.galaxyStarCount, 0);
    expect(container.read(chatStarBurstProvider), isNull);

    repo.controller.add(const ChatStarsEvent(7));
    await _pump();
    await repo.controller.close();
    await sent;

    expect(read().messages.last.message.galaxyStarCount, 7);
    final burst = container.read(chatStarBurstProvider);
    expect(burst?.count, 7);
    final galaxy = container.read(galaxyStarCountProvider.notifier) as _FakeGalaxyCount;
    expect(galaxy.added, 7);
    expect(container.read(galaxyStarCountProvider), 17);
    expect(read().sending, isFalse);
  });

  test('星が生まれなかった往復では、何も知らせない', () async {
    final sent = notifier().send('次の問題お願い');
    await _pump();
    repo.controller.add(_meta);
    repo.controller.add(_done);
    await repo.controller.close();
    await sent;

    expect(read().sending, isFalse);
    expect(read().messages.last.message.galaxyStarCount, 0);
    expect(container.read(chatStarBurstProvider), isNull);
  });

  test('done の後に次の送信を始めたら、前のストリームが閉じても次の送信中の状態は戻らない', () async {
    final first = notifier().send('一つ目');
    await _pump();
    repo.controller.add(_meta);
    repo.controller.add(_done);
    await _pump();
    final firstStream = repo.controller;
    expect(read().sending, isFalse);

    unawaited(notifier().send('二つ目'));
    await _pump();
    expect(read().sending, isTrue);

    // 前の往復の星が届いて、前のストリームが閉じる
    firstStream.add(const ChatStarsEvent(2));
    await firstStream.close();
    await first;
    await _pump();

    expect(read().sending, isTrue, reason: '二つ目の送信はまだ続いている');
    expect(read().messages.firstWhere((m) => m.id == 'A1').message.galaxyStarCount, 2);
    await repo.controller.close();
  });

  test('サーバーの行と stars イベントの中身から、星の数を読む', () {
    final row = {
      'id': 'A1',
      'thread_id': 'T1',
      'role': 'assistant',
      'content': 'x',
      'status': 'complete',
      'galaxy_stars': {
        'count': 3,
        'stars': [
          {'id': 's1', 'title': '新歓イベントの企画', 'star_count': 3},
        ],
      },
      'created_at': '2026-11-29T09:00:00Z',
    };
    expect(ChatMessage.fromMap(row).galaxyStarCount, 3);
    expect(ChatMessage.fromMap({...row, 'galaxy_stars': null}).galaxyStarCount, 0);
    final event = ChatStreamEvent.fromSse('stars', {'count': 5, 'stars': []});
    expect(event, isA<ChatStarsEvent>());
    expect((event! as ChatStarsEvent).count, 5);
    expect(ChatMessage.columns, contains('galaxy_stars'));
  });
}
