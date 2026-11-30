// Learning Galaxy: 銀河ページの「これまでの活動」を、最後に取った値としてローカルに持てること。
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_activity_stats_repository.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_star_count_repository.dart';
import 'package:lefture/infrastructure/local_db/app_database.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late GalaxyActivityStatsRepository activity;
  late GalaxyStarCountRepository stars;
  final at = DateTime.utc(2026, 11, 29, 9);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final client = SupabaseClient('http://localhost', 'anon');
    activity = GalaxyActivityStatsRepository(client, db);
    stars = GalaxyStarCountRepository(client, db);
  });
  tearDown(() => db.close());

  test('星の数の行が無いうちは、何も書かず、何も読めない', () async {
    await activity.writeLocal('u1', GalaxyActivityStats(lectureCount: 1, lectureSeconds: 3600, chatMessageCount: 2, countedAt: at));
    expect(await activity.readLocal('u1'), isNull);
  });

  test('書いた値を読み戻せ、星の数の更新で消えず、ユーザーごとに分かれる', () async {
    await stars.writeLocal('u1', GalaxyStarCounts(totalStars: 10, countedAt: at));
    await stars.writeLocal('u2', GalaxyStarCounts(totalStars: 3, countedAt: at));
    expect(await activity.readLocal('u1'), isNull);

    await activity.writeLocal(
      'u1',
      GalaxyActivityStats(lectureCount: 24, lectureSeconds: 77400, chatMessageCount: 240, countedAt: at),
    );
    final read = await activity.readLocal('u1');
    expect(read!.lectureCount, 24);
    expect(read.lectureHours, closeTo(21.5, 1e-9));
    expect(read.chatMessageCount, 240);
    expect(read.countedAt!.toUtc(), at);

    // 星の数を数え直して書いても、活動の値は残る
    await stars.writeLocal('u1', GalaxyStarCounts(totalStars: 20, countedAt: at.add(const Duration(minutes: 1))));
    expect((await activity.readLocal('u1'))!.lectureCount, 24);
    expect((await stars.readLocal('u1'))!.totalStars, 20);

    // 別のユーザーには影響しない
    expect(await activity.readLocal('u2'), isNull);
  });
}
