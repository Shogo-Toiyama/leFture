// lib/infrastructure/galaxy/galaxy_star_count_repository.dart
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/infrastructure/local_db/app_database.dart';
import 'package:lefture/infrastructure/local_db/app_database_provider.dart';
import 'package:lefture/infrastructure/supabase/supabase_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 集めた星の数(サーバーで数えた値)。
class GalaxyStarCounts {
  const GalaxyStarCounts({
    required this.totalStars,
    this.bySource = const {},
    required this.countedAt,
  });

  /// 集めた星の数(親＋子の合計)。銀河の成長の式に入れる数。
  final int totalStars;

  /// 出どころごとの数({"lecture": 120, "chat": 30})。
  final Map<String, int> bySource;

  /// サーバーで数えた時刻。
  final DateTime countedAt;
}

final galaxyStarCountRepositoryProvider = Provider<GalaxyStarCountRepository>(
  (ref) => GalaxyStarCountRepository(supabase, ref.watch(appDatabaseProvider)),
);

/// 集めた星の数を、サーバー(get_my_galaxy_star_counts)から読み、ローカル(LocalGalaxyStates)に持つ。
///
/// 数えるのはいつもサーバー。ローカルは「最後に数えた数」だけ(開いた瞬間にHomeの銀河を描くため)。
class GalaxyStarCountRepository {
  GalaxyStarCountRepository(this._supabase, this._db);

  final SupabaseClient _supabase;
  final AppDatabase _db;

  String? get currentUserId => _supabase.auth.currentUser?.id;

  /// サーバーに数えてもらう(本人のJWTで呼ぶ。RLSと同じく auth.uid() の星だけを数える)。
  Future<GalaxyStarCounts> fetchFromServer() async {
    final raw = await _supabase.rpc('get_my_galaxy_star_counts');
    final row = raw is List ? (raw.isEmpty ? null : raw.first) : raw;
    final map = row is Map ? Map<String, dynamic>.from(row) : const <String, dynamic>{};
    final bySource = <String, int>{};
    final rawBySource = map['by_source'];
    if (rawBySource is Map) {
      rawBySource.forEach((k, v) {
        if (v is num) bySource['$k'] = v.toInt();
      });
    }
    return GalaxyStarCounts(
      totalStars: (map['total_stars'] as num?)?.toInt() ?? 0,
      bySource: bySource,
      countedAt: DateTime.now().toUtc(),
    );
  }

  /// 最後に数えた数(無ければnull)。
  Future<GalaxyStarCounts?> readLocal(String userId) async {
    final row = await (_db.select(_db.localGalaxyStates)
          ..where((t) => t.userId.equals(userId)))
        .getSingleOrNull();
    if (row == null) return null;
    final bySource = <String, int>{};
    try {
      final decoded = jsonDecode(row.bySourceJson);
      if (decoded is Map) {
        decoded.forEach((k, v) {
          if (v is num) bySource['$k'] = v.toInt();
        });
      }
    } catch (_) {
      // 壊れていたら出どころの内訳だけ捨てる(合計は使える)
    }
    return GalaxyStarCounts(totalStars: row.totalStars, bySource: bySource, countedAt: row.countedAt);
  }

  Future<void> writeLocal(String userId, GalaxyStarCounts counts) {
    return _db.into(_db.localGalaxyStates).insertOnConflictUpdate(
          LocalGalaxyStatesCompanion.insert(
            userId: userId,
            totalStars: counts.totalStars,
            bySourceJson: Value(jsonEncode(counts.bySource)),
            countedAt: counts.countedAt,
          ),
        );
  }
}
