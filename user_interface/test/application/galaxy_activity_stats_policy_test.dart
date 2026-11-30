// Learning Galaxy: 授業・チャットの数をいつ取りに行くか(アプリを開いたとき必ず / 数時間は取らない / 再読み込みでは必ず)。
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/auth/auth_provider.dart';
import 'package:lefture/application/galaxy/galaxy_activity_stats_provider.dart';
import 'package:lefture/application/galaxy/galaxy_star_count_provider.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_activity_stats_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeRepo implements GalaxyActivityStatsRepository {
  _FakeRepo(this.local);

  GalaxyActivityStats? local;
  int fetches = 0;
  GalaxyActivityStats? written;

  @override
  String? get currentUserId => 'u1';

  @override
  Future<GalaxyActivityStats> fetch() async {
    fetches++;
    return GalaxyActivityStats(lectureCount: 10 + fetches, lectureSeconds: 3600, chatMessageCount: 5, countedAt: DateTime.now().toUtc());
  }

  @override
  Future<GalaxyActivityStats?> readLocal(String userId) async => local;

  @override
  Future<void> writeLocal(String userId, GalaxyActivityStats stats) async => written = stats;
}

class _FakeStars extends GalaxyStarCountNotifier {
  static int refreshes = 0;

  @override
  int? build() => 0;

  @override
  Future<void> refresh() async => refreshes++;
}

const _user = User(id: 'u1', appMetadata: {}, userMetadata: {}, aud: 'authenticated', createdAt: '2026-11-01T00:00:00Z');

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 30));

ProviderContainer _container(_FakeRepo repo) {
  final c = ProviderContainer(overrides: [
    currentUserProvider.overrideWithValue(_user),
    galaxyActivityStatsRepositoryProvider.overrideWithValue(repo),
    galaxyStarCountProvider.overrideWith(_FakeStars.new),
  ]);
  addTearDown(c.dispose);
  return c;
}

GalaxyActivityStats _saved(Duration age) => GalaxyActivityStats(
      lectureCount: 3,
      lectureSeconds: 0,
      chatMessageCount: 1,
      countedAt: DateTime.now().toUtc().subtract(age),
    );

void main() {
  test('アプリを開いたときは、保存した値が新しくても必ず取りに行き、取った値を保存する', () async {
    final repo = _FakeRepo(_saved(const Duration(minutes: 1)));
    final c = _container(repo);
    c.read(galaxyActivityStatsProvider); // 開いたときに動き出す
    await _settle();
    expect(repo.fetches, 1);
    expect(c.read(galaxyActivityStatsProvider)!.lectureCount, 11);
    expect(repo.written!.lectureCount, 11);
  });

  test('前面に戻っただけでは、最後に取ってから数時間たつまで取りに行かない', () async {
    final repo = _FakeRepo(null);
    final c = _container(repo);
    c.read(galaxyActivityStatsProvider);
    await _settle();
    expect(repo.fetches, 1);

    await c.read(galaxyActivityStatsProvider.notifier).refreshIfStale();
    await c.read(galaxyActivityStatsProvider.notifier).refreshIfStale();
    expect(repo.fetches, 1, reason: '新しい値があるので通信しない');
  });

  test('最後に取ってから3時間以上たっていれば、前面に戻ったとき取りに行く', () async {
    final repo = _FakeRepo(null);
    final c = _container(repo);
    c.read(galaxyActivityStatsProvider);
    await _settle();
    // 取った時刻を、3時間より前にする
    c.read(galaxyActivityStatsProvider.notifier).state = _saved(const Duration(hours: 3, minutes: 1));
    await c.read(galaxyActivityStatsProvider.notifier).refreshIfStale();
    expect(repo.fetches, 2);
  });

  test('再読み込みは、新しくても必ず取りに行き、集めた星の数もいっしょに数え直す', () async {
    final repo = _FakeRepo(null);
    final c = _container(repo);
    c.read(galaxyActivityStatsProvider);
    await _settle();
    _FakeStars.refreshes = 0;
    await c.read(galaxyActivityStatsProvider.notifier).reloadAll();
    expect(repo.fetches, 2);
    expect(_FakeStars.refreshes, 1);
  });
}
