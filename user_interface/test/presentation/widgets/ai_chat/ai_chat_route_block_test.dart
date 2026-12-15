import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/app/routes.dart';
import 'package:lefture/application/chat/chat_conversation.dart';
import 'package:lefture/application/credit/credit_providers.dart';
import 'package:lefture/infrastructure/chat/chat_repository.dart';
import 'package:lefture/infrastructure/local_db/app_database.dart';
import 'package:lefture/infrastructure/local_db/repositories/chat_cache_drift.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/ai_chat/ai_chat_sheet.dart';
import 'package:lefture/presentation/widgets/ai_chat/chat_world.dart';

import '../../../application/chat/fake_chat_repository.dart';

/// チャットを出さない画面(録音ページ・銀河ページ)でのチャットシートの振る舞い。
/// 銀河ページの星の詳細カードの「スレッドを開く」は、銀河ページの上で直接シートを開く(galaxy_space_view の _openSource)。
void main() {
  late FakeChatRepository repo;
  late AppDatabase db;
  late ProviderContainer container;
  late GoRouter router;
  late BuildContext pageContext;

  setUp(() {
    repo = FakeChatRepository();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        chatRepositoryProvider.overrideWithValue(repo),
        chatCacheDriftProvider.overrideWithValue(ChatCacheDrift(db)),
        creditSummaryProvider.overrideWith((ref) async => throw StateError('offline')),
      ],
    );
    chatReconnectPollInterval = const Duration(milliseconds: 10);
  });

  tearDown(() async {
    await container.read(chatConversationProvider.notifier).settle();
    container.dispose();
    await db.close();
  });

  Future<void> settle(WidgetTester tester, [int ms = 400]) async {
    await tester.pump(Duration(milliseconds: ms));
    await tester.pump(Duration(milliseconds: ms));
  }

  Widget page(String name) => Builder(
    builder: (context) {
      pageContext = context;
      return Scaffold(body: Center(child: Text(name)));
    },
  );

  Future<void> start(WidgetTester tester, String initial) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(path: '/', builder: (_, __) => page('home')),
        GoRoute(path: AppRoutes.learningGalaxy, builder: (_, __) => page('galaxy')),
        GoRoute(path: AppRoutes.recording, builder: (_, __) => page('recording')),
        GoRoute(path: '/other', builder: (_, __) => page('other')),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> openChat(WidgetTester tester) async {
    unawaited(showAiChatSheet(pageContext, world: ChatWorld.universe, threadId: 'T1'));
    await settle(tester);
  }

  void go(WidgetTester tester, String loc) {
    router.go(loc);
  }

  bool chatOpen() => find.byType(AiChatSheet).evaluate().isNotEmpty;

  testWidgets('(a) ホームで開いたまま銀河ページへ移ると、閉じる', (tester) async {
    await start(tester, '/');
    await openChat(tester);
    expect(chatOpen(), isTrue, reason: 'ホームで開けている');
    go(tester, AppRoutes.learningGalaxy);
    await settle(tester);
    expect(find.text('galaxy'), findsOneWidget);
    expect(chatOpen(), isFalse);
  });

  testWidgets('(b) 銀河ページの上で直接開く(スレッドを開く)と、開く', (tester) async {
    await start(tester, AppRoutes.learningGalaxy);
    await openChat(tester);
    expect(chatOpen(), isTrue);
  });

  testWidgets('(c-1) 銀河ページの上で開いたあと、同じ銀河ページ内で画面遷移(go)が起きると閉じる', (tester) async {
    await start(tester, AppRoutes.learningGalaxy);
    await openChat(tester);
    go(tester, '${AppRoutes.learningGalaxy}?x=1');
    await settle(tester);
    expect(chatOpen(), isFalse);
  });

  testWidgets('(c-2) 銀河ページの上で開いたあと、ダイアログ・下から出るシート・画面の push/pop をしても残る', (tester) async {
    await start(tester, AppRoutes.learningGalaxy);
    await openChat(tester);
    unawaited(showDialog<void>(context: pageContext, builder: (_) => const AlertDialog(title: Text('dlg'))));
    await settle(tester);
    expect(chatOpen(), isTrue);
    Navigator.of(tester.element(find.text('dlg'))).pop();
    await settle(tester);
    unawaited(showModalBottomSheet<void>(context: pageContext, builder: (_) => const SizedBox(height: 100, child: Text('sheet'))));
    await settle(tester);
    expect(chatOpen(), isTrue);
    Navigator.of(tester.element(find.text('sheet'))).pop();
    await settle(tester);
    unawaited(router.push('/other'));
    await settle(tester);
    expect(chatOpen(), isTrue);
    router.pop();
    await settle(tester);
    // 銀河ページへ戻ると、そこはチャットを出さない画面なので閉じる
    expect(chatOpen(), isFalse);
  });

  testWidgets('(d) 銀河ページで開いたあと、別のページへ移っても残る(他のページと同じ)', (tester) async {
    await start(tester, AppRoutes.learningGalaxy);
    await openChat(tester);
    go(tester, '/other');
    await settle(tester);
    expect(chatOpen(), isTrue);
  });

  testWidgets('(e) 基準: 録音ページへ移ると閉じる(すでにある挙動)', (tester) async {
    await start(tester, '/');
    await openChat(tester);
    go(tester, AppRoutes.recording);
    await settle(tester);
    expect(chatOpen(), isFalse);
  });
}
