// lib/infrastructure/galaxy/galaxy_activity_stats_repository.dart
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/infrastructure/local_db/app_database.dart';
import 'package:lefture/infrastructure/local_db/app_database_provider.dart';
import 'package:lefture/infrastructure/supabase/supabase_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 銀河ページの Stats: アプリ内の活動の数(サーバーで数えた値)。
class GalaxyActivityStats {
  const GalaxyActivityStats({
    required this.lectureCount,
    required this.lectureSeconds,
    required this.chatMessageCount,
    this.countedAt,
  });

  /// 受けた授業の数(ゴミ箱の講義・コースは除く)。
  final int lectureCount;

  /// 授業の時間(秒)。音声の長さが分かっている講義だけの合計。
  final double lectureSeconds;

  /// 自分が送ったチャットのメッセージの数(消したものは除く)。
  final int chatMessageCount;

  /// サーバーで数えた時刻(分からなければ null)。
  final DateTime? countedAt;

  double get lectureHours => lectureSeconds / 3600;

  Map<String, dynamic> toJson() => {
        'lecture_count': lectureCount,
        'lecture_seconds': lectureSeconds,
        'chat_message_count': chatMessageCount,
      };
}

final galaxyActivityStatsRepositoryProvider = Provider<GalaxyActivityStatsRepository>(
  (ref) => GalaxyActivityStatsRepository(supabase, ref.watch(appDatabaseProvider)),
);

/// 活動の数を、サーバー(get_my_galaxy_activity_stats)から読み、ローカル(LocalGalaxyStates)に最後に取った値を持つ。
/// 開いたとき通信を待たずに前回の値を出し、裏で数え直す(数えるのはいつもサーバー)。
class GalaxyActivityStatsRepository {
  GalaxyActivityStatsRepository(this._supabase, this._db);

  final SupabaseClient _supabase;
  final AppDatabase _db;

  String? get currentUserId => _supabase.auth.currentUser?.id;

  Future<GalaxyActivityStats> fetch() async {
    final raw = await _supabase.rpc('get_my_galaxy_activity_stats');
    final row = raw is List ? (raw.isEmpty ? null : raw.first) : raw;
    final map = row is Map ? Map<String, dynamic>.from(row) : const <String, dynamic>{};
    return _fromMap(map, DateTime.now().toUtc());
  }

  static GalaxyActivityStats _fromMap(Map<String, dynamic> map, DateTime? countedAt) => GalaxyActivityStats(
        lectureCount: (map['lecture_count'] as num?)?.toInt() ?? 0,
        lectureSeconds: (map['lecture_seconds'] as num?)?.toDouble() ?? 0,
        chatMessageCount: (map['chat_message_count'] as num?)?.toInt() ?? 0,
        countedAt: countedAt,
      );

  /// 最後に取った値(無ければ null)。
  Future<GalaxyActivityStats?> readLocal(String userId) async {
    final row = await (_db.select(_db.localGalaxyStates)..where((t) => t.userId.equals(userId))).getSingleOrNull();
    final json = row?.activityStatsJson;
    if (row == null || json == null) return null;
    try {
      final decoded = jsonDecode(json);
      if (decoded is! Map) return null;
      return _fromMap(Map<String, dynamic>.from(decoded), row.activityCountedAt);
    } catch (_) {
      return null; // 壊れていたら無かったことにして、取り直す
    }
  }

  /// 取った値を保存する。星の数の行(最初に作られる)が無ければ何もしない。
  Future<void> writeLocal(String userId, GalaxyActivityStats stats) {
    return (_db.update(_db.localGalaxyStates)..where((t) => t.userId.equals(userId))).write(
      LocalGalaxyStatesCompanion(
        activityStatsJson: Value(jsonEncode(stats.toJson())),
        activityCountedAt: Value(stats.countedAt),
      ),
    );
  }
}
