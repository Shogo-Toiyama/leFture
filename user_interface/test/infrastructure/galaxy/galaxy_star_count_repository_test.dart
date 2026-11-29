// Learning Galaxy: 集めた星の数を、ローカル(LocalGalaxyStates)に書いて読めること。
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/application/galaxy/galaxy_star_count_provider.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_star_count_repository.dart';
import 'package:lefture/infrastructure/local_db/app_database.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late GalaxyStarCountRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = GalaxyStarCountRepository(SupabaseClient('http://localhost', 'anon'), db);
  });
  tearDown(() => db.close());

  test('書いた数を読み戻せ、上書きでき、ユーザーごとに分かれる', () async {
    expect(await repo.readLocal('u1'), isNull);
    final at = DateTime.utc(2026, 11, 29, 9);
    await repo.writeLocal('u1', GalaxyStarCounts(totalStars: 265, bySource: const {'lecture': 265}, countedAt: at));
    await repo.writeLocal('u2', GalaxyStarCounts(totalStars: 3, countedAt: at));
    await repo.writeLocal('u1', GalaxyStarCounts(totalStars: 274, bySource: const {'lecture': 265, 'chat': 9}, countedAt: at));

    final u1 = await repo.readLocal('u1');
    expect(u1!.totalStars, 274);
    expect(u1.bySource, {'lecture': 265, 'chat': 9});
    expect(u1.countedAt.toUtc(), at);
    expect((await repo.readLocal('u2'))!.totalStars, 3);
  });

  test('銀河の形の種は、同じ人なら同じ、違う人なら違う', () {
    expect(galaxySeedForUser(null), 42);
    expect(galaxySeedForUser('5be0566d-9b7a-499f-b7d2-f1c736fd5082'), galaxySeedForUser('5be0566d-9b7a-499f-b7d2-f1c736fd5082'));
    expect(galaxySeedForUser('a'), isNot(galaxySeedForUser('b')));
    expect(galaxySeedForUser('5be0566d-9b7a-499f-b7d2-f1c736fd5082'), inInclusiveRange(0, 0x7fffffff));
  });
}
