// lib/application/galaxy/galaxy_star_count_provider.dart
import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/auth/auth_provider.dart';
import 'package:lefture/core/utils/dev_log.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_star_count_repository.dart';

/// 集めた星の数(親＋子の合計)。まだ分からないあいだは null。
///
/// - 開いたらまずローカル(最後に数えた数)を出し、裏でサーバーに数え直してもらって置き換える。
/// - チャットで星が生まれたら、その場で足して銀河を育て(addBorn)、少し後にサーバーで数え直す。
/// - アプリが前面に戻ったとき・Homeに来たとき・分析完了の通知を受けたときなどにも refresh() を呼ぶ。
/// 数えるのはいつもサーバー(2026-11-28 の決定)。ユーザーが変わったら作り直す。
final galaxyStarCountProvider = NotifierProvider<GalaxyStarCountNotifier, int?>(
  GalaxyStarCountNotifier.new,
);

/// 出どころごとの集めた星の数({"lecture": 120, "chat": 30})。まだ分からないあいだは null。
/// 合計(galaxyStarCountProvider)と同じ数え方・同じ更新で、いっしょに動く。Stats 詳細の内訳に使う(追加の通信はしない)。
final galaxyStarBySourceProvider = NotifierProvider<GalaxyStarBySourceNotifier, Map<String, int>?>(
  GalaxyStarBySourceNotifier.new,
);

class GalaxyStarBySourceNotifier extends Notifier<Map<String, int>?> {
  @override
  Map<String, int>? build() => null;

  void set(Map<String, int>? value) => state = value;

  void add(String source, int count) {
    final current = state;
    if (current == null) return;
    state = {...current, source: (current[source] ?? 0) + count};
  }
}

class GalaxyStarCountNotifier extends Notifier<int?> {
  /// 星が生まれてから、サーバーで数え直すまでの待ち。保存はイベントの前に終わっているので短くてよい。
  static const recountDelay = Duration(seconds: 2);

  GalaxyStarCountRepository get _repo => ref.read(galaxyStarCountRepositoryProvider);
  String? _userId;
  Future<void>? _inFlight;
  Timer? _recount;

  @override
  int? build() {
    _userId = ref.watch(currentUserProvider)?.id;
    ref.onDispose(() => _recount?.cancel());
    final uid = _userId;
    if (uid == null) return null;
    unawaited(_loadLocalThenRefresh(uid));
    return null;
  }

  Future<void> _loadLocalThenRefresh(String uid) async {
    try {
      final local = await _repo.readLocal(uid);
      if (local != null && _userId == uid && state == null) {
        state = local.totalStars;
        ref.read(galaxyStarBySourceProvider.notifier).set(local.bySource);
      }
    } catch (e) {
      DevLog.add('⚠️ [Galaxy] failed to read local star count: $e');
    }
    await refresh();
  }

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
      final counts = await _repo.fetchFromServer();
      if (_userId != uid) return;
      state = counts.totalStars;
      ref.read(galaxyStarBySourceProvider.notifier).set(counts.bySource);
      await _repo.writeLocal(uid, counts);
    } catch (e) {
      // オフラインなど。最後に数えた数のまま(次の refresh で直る)
      DevLog.add('⚠️ [Galaxy] failed to count stars on the server: $e');
    }
  }

  /// チャットで星が生まれた直後に、その場で数を足す(銀河がすぐ育つ)。正しい数はこの後サーバーで数え直す。
  void addBorn(int count) {
    if (count <= 0 || _userId == null) return;
    state = (state ?? 0) + count;
    ref.read(galaxyStarBySourceProvider.notifier).add('chat', count);
    _recount?.cancel();
    _recount = Timer(recountDelay, () => unawaited(refresh()));
  }
}

/// 銀河の形の種。人ごとに形が違い、同じ人ならいつも同じ形になるよう、ユーザーIDから決める(FNV-1a)。
/// ユーザーが分からないときは、今までの既定の種(42)。見た目を選べるようになったら、銀河のテーブルに持つ。
int galaxySeedForUser(String? userId) {
  if (userId == null || userId.isEmpty) return 42;
  var h = 0x811c9dc5;
  for (final c in userId.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}
