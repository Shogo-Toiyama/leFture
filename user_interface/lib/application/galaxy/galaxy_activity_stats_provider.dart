// lib/application/galaxy/galaxy_activity_stats_provider.dart
import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/auth/auth_provider.dart';
import 'package:lefture/application/galaxy/galaxy_star_count_provider.dart';
import 'package:lefture/core/utils/dev_log.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_activity_stats_repository.dart';

/// 銀河ページの Stats(授業・チャットの数)。まだ分からないあいだは null。
///
/// 取りに行くタイミング(講義など、ほかのデータと同じ考え方):
/// - アプリを開いたとき(ユーザーが決まったとき)は、必ず取りに行く。
/// - 銀河ページを開いたときも、すぐ取りに行く(取れなければ今の値のまま、取れたら書き換える)。
/// - それ以外は [staleAfter] のあいだ、そのまま使う。
/// - 前面に戻ったとき・オンラインに戻ったときは、最後に取ってから [staleAfter] 以上たっていれば取りに行く([refreshIfStale])。
/// - 明示的な再読み込み(Homeの引っ張って更新・銀河ページとStats詳細の更新ボタン・銀河ページを開いたとき)は、必ず取りに行く([reloadAll])。
/// 取った値はローカルに持ち、開いたらすぐ出す(通信を待たないので、数字が後から変わらない)。
final galaxyActivityStatsProvider = NotifierProvider<GalaxyActivityStatsNotifier, GalaxyActivityStats?>(
  GalaxyActivityStatsNotifier.new,
);

class GalaxyActivityStatsNotifier extends Notifier<GalaxyActivityStats?> {
  /// この時間より新しい値は、自動では数え直さない(明示的な再読み込みは別)。
  static const staleAfter = Duration(hours: 3);

  GalaxyActivityStatsRepository get _repo => ref.read(galaxyActivityStatsRepositoryProvider);
  String? _userId;
  Future<void>? _inFlight;

  @override
  GalaxyActivityStats? build() {
    _userId = ref.watch(currentUserProvider)?.id;
    final uid = _userId;
    if (uid == null) return null;
    unawaited(_loadLocalThenRefresh(uid));
    return null;
  }

  Future<void> _loadLocalThenRefresh(String uid) async {
    await _loadLocal(uid);
    // アプリを開いたときは、ローカルの値が新しくても必ず取りに行く
    await refresh();
  }

  Future<void> _loadLocal(String uid) async {
    try {
      final local = await _repo.readLocal(uid);
      if (local != null && _userId == uid && state == null) state = local;
    } catch (e) {
      DevLog.add('⚠️ [Galaxy] failed to read local activity stats: $e');
    }
  }

  /// 前面に戻ったとき・オンラインに戻ったときに呼ぶ。値が [staleAfter] より新しければ何もしない。
  Future<void> refreshIfStale() async {
    final countedAt = state?.countedAt;
    if (countedAt != null && DateTime.now().toUtc().difference(countedAt.toUtc()) < staleAfter) return;
    await refresh();
  }

  /// 明示的な再読み込み(更新ボタン・Homeの引っ張って更新): 活動の数と、集めた星の数をいっしょに数え直す。
  Future<void> reloadAll() => Future.wait([
        refresh(),
        ref.read(galaxyStarCountProvider.notifier).refresh(),
      ]);

  /// サーバーに数え直してもらう。同時に何度呼ばれても、走るのは1回。
  Future<void> refresh() {
    final running = _inFlight;
    if (running != null) return running;
    final future = _refresh().whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }

  Future<void> _refresh() async {
    final uid = _userId;
    if (uid == null || _repo.currentUserId != uid) return;
    try {
      final stats = await _repo.fetch();
      if (_userId != uid) return;
      state = stats;
      await _repo.writeLocal(uid, stats);
    } catch (e) {
      // オフラインなど。最後に取った値のまま(次に開いたときに直る)
      DevLog.add('⚠️ [Galaxy] failed to count activity on the server: $e');
    }
  }
}
