// lib/infrastructure/galaxy/galaxy_space_repository.dart
//
// 星空View 用に、本人の星と星雲・星座を読む(Web の webapp/src/lib/space/galaxyStarList.ts と galaxyGroups.ts と同じ読み方)。
// ローカル(LocalGalaxyStars / LocalGalaxyGroups)に写しを持ち、開いた瞬間はそれで描く。
//
// 同期: 毎回、サーバーから「id と updated_at だけ」を読み、ローカルと比べる。
//   - 新しい星・updated_at が変わった星だけ、行を取り直す。
//   - サーバーに無くなった星はローカルから消す(講義の再分析・完全削除・スレッドの完全削除は行ごと消えるので、
//     updated_at の差分だけでは気づけない)。
//   - 講義の星の「講義かコースがゴミ箱にある」は星の行が変わらないので、毎回講義とコースを調べて hidden に入れる。
//   - 星雲・星座の仲間は少ないので毎回全部読む。
// 星雲・星座のテーブルがまだ無い(migration の前)ときは、無いものとして扱う。

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/core/utils/dev_log.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';
import 'package:lefture/infrastructure/local_db/app_database.dart';
import 'package:lefture/infrastructure/local_db/app_database_provider.dart';
import 'package:lefture/infrastructure/supabase/supabase_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final galaxySpaceRepositoryProvider = Provider<GalaxySpaceRepository>(
  (ref) => GalaxySpaceRepository(supabase, ref.watch(appDatabaseProvider)),
);

/// 星空View に出すもの: 本人の星と、いま見せる星雲・星座(仲間の星が消えた分は外したもの)。
class GalaxySpaceData {
  const GalaxySpaceData(this.stars, this.groups);
  final List<GalaxyStar> stars;
  final List<GalaxyGroup> groups;
}

class GalaxySpaceRepository {
  GalaxySpaceRepository(this._supabase, this._db);

  final SupabaseClient _supabase;
  final AppDatabase _db;
  static const _page = 1000;
  static const _chunk = 200;
  static const _missingTable = {'PGRST205', '42P01'};
  static const _starCols = 'id,title,description,source,source_id,occurred_at,children,visual_attributes,updated_at';
  /// 最後の同期で取り直した・消した数(ログと確認用)。
  String? lastSync;
  static const _groupCols = 'id,kind,slot,name,summary,story,shape,art,layout,born_at,updated_at';

  // ---------- ローカル ----------

  /// ローカルの写しから組み立てる。まだ一度も同期していなければ null。
  Future<GalaxySpaceData?> readLocal(String userId) async {
    final starRows = await (_db.select(_db.localGalaxyStars)..where((t) => t.userId.equals(userId))).get();
    if (starRows.isEmpty) return null;
    final groupRows = await (_db.select(_db.localGalaxyGroups)..where((t) => t.userId.equals(userId))).get();
    final stars = [
      for (final r in starRows)
        if (!r.hidden) galaxyStarFromRow(jsonDecode(r.rowJson) as Map<String, dynamic>),
    ]..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
    final groups = [
      for (final r in groupRows)
        galaxyGroupFromRow(jsonDecode(r.rowJson) as Map<String, dynamic>, jsonDecode(r.membersJson) as List),
    ]..sort((a, b) => a.bornAt.compareTo(b.bornAt));
    return GalaxySpaceData(stars, visibleGalaxyGroups(groups, {for (final s in stars) s.id}));
  }

  // ---------- 同期 ----------

  /// サーバーと突き合わせてローカルを最新にし、組み立てた結果を返す。
  Future<GalaxySpaceData> sync(String userId) async {
    final stars = await _syncStars(userId);
    final groups = await _syncGroups(userId);
    lastSync = 'stars fetched ${stars.$1} removed ${stars.$2} hidden ${stars.$3}; groups fetched ${groups.$1} removed ${groups.$2}';
    DevLog.add('🌌 [GalaxySpace] sync: $lastSync');
    return (await readLocal(userId)) ?? const GalaxySpaceData([], []);
  }

  Future<(int, int, int)> _syncStars(String userId) async {
    // 1) サーバーの id と updated_at と、講義の星の講義 id
    final versions = <String, String>{};
    final lectureOf = <String, String>{};
    for (var from = 0;; from += _page) {
      final data = await _supabase
          .from('galaxy_stars')
          .select('id,updated_at,source,source_id')
          .eq('user_id', userId)
          .isFilter('deleted_at', null)
          .not('earned_at', 'is', null)
          .order('id', ascending: true)
          .range(from, from + _page - 1);
      for (final r in data) {
        versions[r['id'] as String] = r['updated_at'] as String;
        if (r['source'] == 'lecture' && r['source_id'] is String) lectureOf[r['id'] as String] = r['source_id'] as String;
      }
      if (data.length < _page) break;
    }

    // 2) ローカルと比べる
    final local = await (_db.select(_db.localGalaxyStars)..where((t) => t.userId.equals(userId))).get();
    final localVersion = {for (final r in local) r.id: r.updatedAt};
    final gone = [for (final id in localVersion.keys) if (!versions.containsKey(id)) id];
    final changed = [
      for (final e in versions.entries)
        if (localVersion[e.key] == null || !_sameTime(localVersion[e.key]!, e.value)) e.key,
    ];

    // 3) 変わった星だけ行を取る
    final fetched = <Map<String, dynamic>>[];
    for (var i = 0; i < changed.length; i += _chunk) {
      final ids = changed.sublist(i, _end(i, changed.length));
      fetched.addAll(await _supabase.from('galaxy_stars').select(_starCols).eq('user_id', userId).inFilter('id', ids));
    }

    // 4) 講義の星: 講義かそのコースがゴミ箱にあるものを hidden に
    final hiddenLectures = await _trashedLectures(lectureOf.values.toSet().toList());

    await _db.transaction(() async {
      if (gone.isNotEmpty) {
        await (_db.delete(_db.localGalaxyStars)..where((t) => t.userId.equals(userId) & t.id.isIn(gone))).go();
      }
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(_db.localGalaxyStars, [
          for (final r in fetched)
            LocalGalaxyStarsCompanion.insert(
              userId: userId,
              id: r['id'] as String,
              updatedAt: r['updated_at'] as String,
              rowJson: jsonEncode(r),
            ),
        ]);
      });
      // hidden はすべての講義の星について毎回書き直す(星の行が変わらなくても、講義のゴミ箱は変わるため)
      final hide = [for (final e in lectureOf.entries) if (hiddenLectures.contains(e.value)) e.key];
      await (_db.update(_db.localGalaxyStars)..where((t) => t.userId.equals(userId)))
          .write(const LocalGalaxyStarsCompanion(hidden: Value(false)));
      if (hide.isNotEmpty) {
        await (_db.update(_db.localGalaxyStars)..where((t) => t.userId.equals(userId) & t.id.isIn(hide)))
            .write(const LocalGalaxyStarsCompanion(hidden: Value(true)));
      }
    });
    return (fetched.length, gone.length, lectureOf.values.where(hiddenLectures.contains).length);
  }

  /// 講義かそのコースがゴミ箱にある講義の id。サーバーに無い講義も含める(星だけ残っている状態は出さない)。
  Future<Set<String>> _trashedLectures(List<String> lectureIds) async {
    final out = <String>{};
    for (var i = 0; i < lectureIds.length; i += _chunk) {
      final ids = lectureIds.sublist(i, _end(i, lectureIds.length));
      final lectures = await _supabase.from('lectures').select('id,deleted_at,course_id').inFilter('id', ids);
      final courseIds = {for (final l in lectures) if (l['course_id'] is String) l['course_id'] as String}.toList();
      final deadCourses = <String>{};
      if (courseIds.isNotEmpty) {
        final courses = await _supabase.from('courses').select('id,deleted_at').inFilter('id', courseIds);
        for (final c in courses) {
          if (c['deleted_at'] != null) deadCourses.add(c['id'] as String);
        }
      }
      final live = <String>{};
      for (final l in lectures) {
        final course = l['course_id'];
        if (l['deleted_at'] == null && !(course is String && deadCourses.contains(course))) live.add(l['id'] as String);
      }
      out.addAll(ids.where((id) => !live.contains(id)));
    }
    return out;
  }

  Future<(int, int)> _syncGroups(String userId) async {
    final List<Map<String, dynamic>> versions;
    try {
      versions = await _supabase
          .from('galaxy_groups')
          .select('id,updated_at')
          .eq('user_id', userId)
          .isFilter('deleted_at', null);
    } on PostgrestException catch (e) {
      if (_missingTable.contains(e.code)) return (0, 0);
      rethrow;
    }
    final server = {for (final r in versions) r['id'] as String: r['updated_at'] as String};
    final local = await (_db.select(_db.localGalaxyGroups)..where((t) => t.userId.equals(userId))).get();
    final localVersion = {for (final r in local) r.id: r.updatedAt};
    final gone = [for (final id in localVersion.keys) if (!server.containsKey(id)) id];
    final changed = [
      for (final e in server.entries)
        if (localVersion[e.key] == null || !_sameTime(localVersion[e.key]!, e.value)) e.key,
    ];
    final fetched = changed.isEmpty
        ? const <Map<String, dynamic>>[]
        : await _supabase.from('galaxy_groups').select(_groupCols).eq('user_id', userId).inFilter('id', changed);
    final members = server.isEmpty
        ? const <Map<String, dynamic>>[]
        : await _supabase.from('galaxy_group_members').select('group_id,star_id,role').eq('user_id', userId);
    final byGroup = <String, List<Map<String, dynamic>>>{};
    for (final m in members) {
      byGroup.putIfAbsent(m['group_id'] as String, () => []).add({'star_id': m['star_id'], 'role': m['role']});
    }

    await _db.transaction(() async {
      if (gone.isNotEmpty) {
        await (_db.delete(_db.localGalaxyGroups)..where((t) => t.userId.equals(userId) & t.id.isIn(gone))).go();
      }
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(_db.localGalaxyGroups, [
          for (final r in fetched)
            LocalGalaxyGroupsCompanion.insert(
              userId: userId,
              id: r['id'] as String,
              updatedAt: r['updated_at'] as String,
              rowJson: jsonEncode(r),
            ),
        ]);
      });
      for (final id in server.keys) {
        await (_db.update(_db.localGalaxyGroups)..where((t) => t.userId.equals(userId) & t.id.equals(id)))
            .write(LocalGalaxyGroupsCompanion(membersJson: Value(jsonEncode(byGroup[id] ?? const []))));
      }
    });
    return (fetched.length, gone.length);
  }

  /// 講義のコース(講義を開く道のりに要る)。まずローカル、無ければサーバー。コース未設定なら null
  Future<String?> courseIdOfLecture(String lectureId) async {
    final local = await (_db.select(_db.localLectures)..where((t) => t.id.equals(lectureId))).getSingleOrNull();
    if (local != null) return local.courseId;
    final row = await _supabase.from('lectures').select('course_id').eq('id', lectureId).maybeSingle();
    return row?['course_id'] as String?;
  }

  static int _end(int i, int length) => i + _chunk > length ? length : i + _chunk;

  /// 書式の違い(タイムゾーン表記・小数秒の桁)に左右されないよう、時刻として比べる。
  static bool _sameTime(String a, String b) {
    final x = DateTime.tryParse(a);
    final y = DateTime.tryParse(b);
    return x != null && y != null ? x.isAtSameMomentAs(y) : a == b;
  }
}

/// サーバーの galaxy_stars の行(星空で読む列)から。
GalaxyStar galaxyStarFromRow(Map<String, dynamic> r) {
  final visual = r['visual_attributes'];
  final color = visual is Map ? visual['color'] : null;
  final children = r['children'];
  return GalaxyStar(
    id: r['id'] as String,
    title: r['title'] as String? ?? '',
    description: r['description'] as String? ?? '',
    source: r['source'] as String,
    sourceId: r['source_id'] as String?,
    occurredAt: r['occurred_at'] as String,
    children: [
      if (children is List)
        for (final c in children)
          if (GalaxyStarChild.fromJson(c) case final child?) child,
    ],
    color: color is num && color >= 0 && color <= 1 ? color.toDouble() : null,
  );
}

/// サーバーの galaxy_groups の行と、その仲間([{"star_id", "role"}])から。
GalaxyGroup galaxyGroupFromRow(Map<String, dynamic> r, List<dynamic> members) {
  return GalaxyGroup(
    id: r['id'] as String,
    kind: r['kind'] == 'nebula' ? GalaxyGroupKind.nebula : GalaxyGroupKind.constellation,
    slot: (r['slot'] as num).toInt(),
    name: r['name'] as String? ?? '',
    summary: r['summary'] as String? ?? '',
    story: r['story'] as String?,
    shape: r['shape'] as String?,
    art: ConstellationArt.fromJson(r['art']),
    layout: ConstellationLayout.fromJson(r['layout']),
    bornAt: r['born_at'] as String,
    members: [
      for (final m in members)
        if (m is Map && m['star_id'] is String)
          GalaxyGroupMember(
            m['star_id'] as String,
            GalaxyMemberRole.values.asNameMap()[m['role']] ?? GalaxyMemberRole.member,
          ),
    ],
  );
}
