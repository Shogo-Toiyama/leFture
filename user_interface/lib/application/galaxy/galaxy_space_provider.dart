// lib/application/galaxy/galaxy_space_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lefture/application/auth/auth_provider.dart';
import 'package:lefture/core/utils/dev_log.dart';
import 'package:lefture/infrastructure/galaxy/galaxy_space_repository.dart';

export 'package:lefture/infrastructure/galaxy/galaxy_space_repository.dart' show GalaxySpaceData;

/// 星空View に出す星と星雲・星座。
/// 1. ローカルの写しがあれば、まずそれを出す(通信を待たずに星空を描く)。
/// 2. 裏でサーバーと突き合わせ、変わっていれば新しい値を出す。
///    通信に失敗しても、ローカルの写しがあればそのまま見せ続ける(無ければエラー)。
/// 星空を閉じたら捨てる。ユーザーが変わったら作り直す。
final galaxySpaceProvider = StreamProvider.autoDispose<GalaxySpaceData>((ref) async* {
  final uid = ref.watch(currentUserProvider)?.id;
  if (uid == null) {
    yield const GalaxySpaceData([], []);
    return;
  }
  final repo = ref.read(galaxySpaceRepositoryProvider);
  final local = await repo.readLocal(uid);
  if (local != null) yield local;
  try {
    yield await repo.sync(uid);
  } catch (e) {
    DevLog.add('⚠️ [GalaxySpace] sync failed: $e');
    if (local == null) rethrow;
  }
});
