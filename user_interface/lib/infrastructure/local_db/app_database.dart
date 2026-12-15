import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

class LocalOutbox extends Table {
  IntColumn get id => integer().autoIncrement()();

  // folders / lectures / assets とか
  TextColumn get entityType => text()();

  // LectureFolderなら folderId
  TextColumn get entityId => text()();

  // rename / favorite / delete / move / create 等
  TextColumn get op => text()();

  // 書き込み時点のスナップショットは持たない設計に変更(OutboxPushHandlerが
  // push実行時に対応するLocal*テーブルの最新行から都度payloadを組み立てるため)。
  // 過去互換のため列自体は残すが、新しい書き込み経路では使わない。
  TextColumn get payloadJson => text().nullable()();

  // サーバ時刻ではなくローカルキュー順序用
  DateTimeColumn get enqueuedAt => dateTime().withDefault(currentDateAndTime)();

  // リトライ管理(LocalUploadJobsと同じパターン)
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();

  // 最大リトライ回数を超えた行。削除はせず、自動リトライの対象から外すだけ
  // (診断・手動リカバリのためデータは残す)。
  BoolColumn get givenUp => boolean().withDefault(const Constant(false))();
}

class LocalLectures extends Table {
  TextColumn get id => text()(); // uuid
  TextColumn get userId => text()();

  TextColumn get courseId => text().nullable()(); // null = コース未設定
  TextColumn get title => text().nullable()();
  TextColumn get titleGenerated => text().nullable()();

  IntColumn get expectedChunks => integer().nullable()();

  DateTimeColumn get lectureDatetime => dateTime().nullable()();

  IntColumn get sortOrder => integer().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  // Groq Whisper に渡すコンテキスト文字列（コースタイトル＋過去キーワード）
  TextColumn get whisperContext => text().nullable()();

  // AI生成サマリー、マスター音声のR2 storage path、汎用メタデータ(jsonb)。
  // 講義詳細ページのオフライン化のため追加(いずれもクライアントからは
  // 編集しないので、Outbox送信側では扱わずPullでのみ更新する)。
  TextColumn get summary => text().nullable()();
  TextColumn get audioPath => text().nullable()();
  TextColumn get metadataJson => text().nullable()();

  // local_only / synced / needs_sync
  TextColumn get syncStatus =>
      text().withDefault(const Constant('local_only'))();

  // 講義詳細を最後に開いた時刻(ローカルキャッシュのLRU判定用)
  DateTimeColumn get lastAccessedAt => dateTime().nullable()();

  // trueの間は容量制限のLRU剥がし対象から除外する(明示的ダウンロード用)
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();

  // trueの間、LectureOutboxPushHandlerが「移動元のTopic Mapをstale化(remove)」+
  // 「移動先(=現在のcourseId)のTopic Mapをstale化(add)」をpush時に送信し、
  // 両方成功したらfalseに戻す。移動元が「コース未設定(null)」だった場合も
  // 区別できるよう、courseIdとは別にこのフラグを持つ。
  // 削除の場合はcourseId自体がdeletedAt付きで残るので、このフラグは使わない
  // (courseIdとdeletedAtを見てremoveすればよい)。
  BoolColumn get topicMapMovePending =>
      boolean().withDefault(const Constant(false))();
  // 移動直前(上書きされる前)のcourseId。移動元が「コース未設定」だった場合はnull。
  TextColumn get pendingTopicMapStaleCourseId => text().nullable()();

  // 自動分析を開始するかどうかの設定フラグ
  BoolColumn get autoStartAnalysis =>
      boolean().withDefault(const Constant(true))();

  // リアルタイム文字起こしを行うかどうかの設定フラグ
  BoolColumn get isRealtime => boolean().withDefault(const Constant(true))();

  // 録音言語(ASRに明示的に渡す言語コード)。null = Whisperの自動言語判定に任せる。
  TextColumn get recordingLanguage => text().nullable()();

  // コンテンツ生成(Review Card/Deep Note等)の出力言語。null = recordingLanguageに
  // フォールバック(バックエンド側で解決)。
  TextColumn get displayLanguage => text().nullable()();

  // この講義の分析で消費されたクレジット量（マイクロクレジット単位: 1 credit = 1,000,000 micro-credits）。
  IntColumn get creditsUsed => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalLectureAssets extends Table {
  TextColumn get id => text()(); // uuid
  TextColumn get userId => text()();
  TextColumn get lectureId => text()(); // uuid

  TextColumn get type => text()(); // "audio"

  RealColumn get startTime => real().withDefault(const Constant(0.0))();

  // このアセット(チャンク)がカバーする音声の絶対終端秒(startTime + 実データ長/32000)。
  // onChunkReady/flush時点でチャンクのバイト長が判明しているため、そのまま書ける。
  // 録音を最後まで正常に終えたセッションでは使わず、Recording Recoveryが
  // 「クラッシュで失われたテール(AudioChunkerの未flushバッファ)をmaster_audio.raw
  // から正しいバイト位置で切り出す」ために使う唯一の情報源。この列が欠けている
  // (この変更より前に録られた)チャンクが1件でもあれば、Recoveryはテール回収を
  // 諦めて末尾切れを許容する側にフォールバックする。
  RealColumn get endTime => real().nullable()();

  IntColumn get sequenceIndex => integer().withDefault(const Constant(0))();

  TextColumn get localPath => text().nullable()();

  TextColumn get storageBucket => text().nullable()();
  TextColumn get storagePath => text().nullable()();

  // queued / uploading / uploaded / failed
  TextColumn get uploadStatus => text().withDefault(const Constant('queued'))();

  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalUploadJobs extends Table {
  TextColumn get id => text()(); // uuid
  TextColumn get userId => text()();

  TextColumn get kind => text().withDefault(const Constant('audio_upload'))();

  TextColumn get lectureId => text()();
  TextColumn get assetId => text()();

  // queued / uploading / done / failed
  TextColumn get status => text().withDefault(const Constant('queued'))();

  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalCourses extends Table {
  TextColumn get id => text()(); // uuid
  TextColumn get userId => text()();

  TextColumn get courseTitle => text()();
  TextColumn get courseCode => text().nullable()();
  TextColumn get summary => text().nullable()();

  // course_attributes への参照
  TextColumn get schoolId => text().nullable()();
  TextColumn get yearId => text().nullable()();
  TextColumn get termId => text().nullable()();
  TextColumn get subjectId => text().nullable()();
  TextColumn get professorId => text().nullable()();

  // icon/color 等。jsonbはTEXTでシリアライズしてそのまま保存
  TextColumn get metadataJson => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  TextColumn get syncStatus =>
      text().withDefault(const Constant('local_only'))();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalCourseAttributes extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();

  // "school" / "year" / "term" / "subject"
  TextColumn get attributeType => text()();
  TextColumn get attributeName => text()();
  TextColumn get metadataJson => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  TextColumn get syncStatus =>
      text().withDefault(const Constant('local_only'))();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalAnnouncements extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get lectureId => text()();

  // TODO / EVENT / HINT / INFO
  TextColumn get type => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get location => text().nullable()();
  // SID(例: "S042")は文字列参照であり数値ではない。Supabase側も文字列。
  TextColumn get startSid => text().nullable()();
  TextColumn get endSid => text().nullable()();
  TextColumn get relatedTopicTitle => text().nullable()();
  TextColumn get datetimeParametersJson => text().nullable()();

  // ユーザーがローカルで「完了」をトグルできるため書き込み系に分類
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get metadataJson => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  TextColumn get syncStatus =>
      text().withDefault(const Constant('local_only'))();

  @override
  Set<Column> get primaryKey => {id, userId};
}

/// 録音中のワンタップリアクション(fun/difficult/revisit)と短文メモ。
/// 1タップ = 1つのタイムスタンプ付きイベントで、LocalFunFacts.reactionの
/// ような「1行に対するトグル」とは性質が違うため、クライアント発の新規行を
/// 都度作るLocalLectures/LocalAnnouncements寄りのパターンにしている。
class LocalLectureMoments extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get lectureId => text()();

  // fun / difficult / revisit / note
  TextColumn get momentType => text()();
  TextColumn get noteText => text().nullable()();
  // 録音開始からの経過秒(RecordingState.elapsedSecondsと同じ単位)。
  // Supabase側がint2で作成されているため、ここも小数を持たない整数秒とする。
  IntColumn get timestampSec => integer()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  DateTimeColumn get lastSyncedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, userId};
}

/// オンデバイスASR(sherpa_onnx)のモデルのローカルキャッシュ管理。
/// PKはgroupKey — 全言語共有の`_vad`/`_whisper`の2行のみが存在する。
/// engineCompatVersion/modelVersionをマニフェストと突き合わせてバージョン
/// 整合性を判定する。
class LocalAsrModels extends Table {
  TextColumn get groupKey => text()(); // modelIdそのもの、または_vad/_whisper
  TextColumn get modelId => text()();
  IntColumn get engineCompatVersion => integer()();
  IntColumn get modelVersion => integer()();
  TextColumn get localPath => text()();
  IntColumn get sizeBytes => integer()();
  // downloading / ready / failed / paused
  TextColumn get status => text()();
  DateTimeColumn get downloadedAt => dateTime().nullable()();
  // 実際にASRエンジンが起動成功した最終時刻(LRU退避の判定用)。
  // ダウンロード完了時点では更新しない。
  DateTimeColumn get lastUsedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {groupKey};
}

// ===== 読み取り専用キャッシュ(サーバー生成コンテンツ)、一部ローカル編集可 =====

class LocalFunFacts extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get lectureId => text()();

  TextColumn get title => text().nullable()();
  TextColumn get hook => text()();
  TextColumn get body => text()();
  // サーバーの`metadata`(jsonb)のキャッシュ。reactionは別カラムで管理するため
  // ここには含まれない可能性がある(push時にreaction列の値をマージする)。
  TextColumn get metadataJson => text().nullable()();

  // ユーザーがローカルで即時更新できる唯一のフィールド(Like/Dislike)。
  // "like" / "dislike" / null
  TextColumn get reaction => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  // Supabase側に自動更新トリガーが設定されたため、差分Pullの基準を
  // created_atからこちらに統一した。
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  // このローカル行をいつ取得したか(差分Pullの鮮度管理用)
  DateTimeColumn get lastSyncedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalReviewCards extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get lectureId => text()();

  IntColumn get topicNumber => integer()();
  // jsonb配列 [{type, text, items[]}, ...] をそのままTEXTで保存
  TextColumn get cardContentJson => text()();
  // hook / core_why / gotcha / next_action
  TextColumn get cardType => text()();
  TextColumn get title => text().nullable()();
  TextColumn get heroEmoji => text().nullable()();
  // サーバーの`metadata`(jsonb)。reaction("like"/"dislike")やsaved(bool)を
  // ここに格納する。ユーザーがローカルで即時更新できる唯一のフィールド群。
  TextColumn get metadataJson => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get lastSyncedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalDeepNotes extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get lectureId => text()();

  IntColumn get topicNumber => integer()();
  TextColumn get noteContents => text()(); // Markdown文字列
  // サーバーの`metadata`(jsonb)。reaction("like"/"dislike")やsaved(bool)を
  // ここに格納する。ユーザーがローカルで即時更新できる唯一のフィールド群。
  TextColumn get metadataJson => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get lastSyncedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalKeywords extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get lectureId => text()();

  IntColumn get topicNumber => integer()();
  TextColumn get keyword => text()();
  TextColumn get definition => text()();
  TextColumn get metadataJson => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get lastSyncedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalLectureTopics extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get lectureId => text()();

  // Supabase側カラム名は `index`(SQL予約語のためリネーム)
  IntColumn get topicIndex => integer()();
  TextColumn get topicTitle => text()();
  TextColumn get topicType => text()();
  TextColumn get summary => text().nullable()();
  // SID(例: "S042")は文字列参照であり数値ではない。Supabase側も文字列。
  TextColumn get startSid => text().nullable()();
  TextColumn get endSid => text().nullable()();
  // R2キャッシュ(r2_cache/)と連携するstorage path。実ファイル本体はここに持たない
  TextColumn get imagePath => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get lastSyncedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalTopicMaps extends Table {
  TextColumn get courseId => text()();
  TextColumn get userId => text()();

  TextColumn get mapJson => text()(); // jsonb(ノード/エッジ構造)をそのまま保存
  // Lectureの削除/移動でstaleになり、まだ修復されていないことを示す。
  // trueの間はUIが「Recreate Topic Map」を案内する。
  BoolColumn get isStale => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get lastSyncedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {courseId, userId};
}

// ===== AIチャットの表示用キャッシュ =====
//
// 正しいのはいつもサーバー(chat_threads / chat_messages)。ここは開いた瞬間に前回の内容を出すためだけの
// キャッシュで、スレッドを開くたび・一覧を読み直すたびにサーバーの内容で丸ごと置き換える
// (webでの編集・再生成・削除を正しく映すため、差分のマージはしない)。書き込み(送信・編集・削除)は
// バックエンド経由だけで、ここに先に書くことはしない。行はサーバーの行をそのままJSONで持つので、
// サーバー側で列が増えても、型(ChatThread / ChatMessage)の読み取りを直すだけで済む。

class LocalChatThreads extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  DateTimeColumn get lastMessageAt => dateTime()();
  // サーバーの行(Supabaseから読んだMap)をそのままJSON化したもの
  TextColumn get rowJson => text()();

  @override
  Set<Column> get primaryKey => {id, userId};
}

class LocalChatMessages extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get threadId => text()();
  DateTimeColumn get createdAt => dateTime()();
  // サーバーの行(Supabaseから読んだMap)をそのままJSON化したもの
  TextColumn get rowJson => text()();

  @override
  Set<Column> get primaryKey => {id, userId};
}

// ===== Learning Galaxy =====

/// 集めた星の数を、サーバーで最後に数えた値として持つ(1ユーザー1行)。
///
/// 星を数えるのはいつもサーバー(get_my_galaxy_star_counts)。ここは、開いた瞬間に前回の数で
/// Homeの銀河を描くためと、星が生まれた直後に数をその場で足して見せるためだけに持つ。
/// 星そのものは星空View 用に LocalGalaxyStars に持つ(2026-12-15 から。それまでは持たなかった)。
class LocalGalaxyStates extends Table {
  TextColumn get userId => text()();
  // 集めた星の数(親＋子の合計)
  IntColumn get totalStars => integer()();
  // 出どころごとの数 {"lecture": 120, "chat": 30} をそのままJSON化したもの
  TextColumn get bySourceJson => text().withDefault(const Constant('{}'))();
  // サーバーで数えた時刻(その場で足しただけのときは更新しない)
  DateTimeColumn get countedAt => dateTime()();
  // 銀河ページの「これまでの活動」(授業の数・時間・チャットの数)を最後に取った値をJSON化したもの。
  // 開いたとき、通信を待たずにこの値を出す。まだ取っていなければ null。
  TextColumn get activityStatsJson => text().nullable()();
  // その値をサーバーで数えた時刻
  DateTimeColumn get activityCountedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {userId};
}

/// 星空View の星(Supabase の galaxy_stars の写し。1行 = 生きていて銀河に加わっている星1つ)。
/// 星空を開いた瞬間に通信を待たずに描くため(2026-12-15 の決定。11-28 の「星そのものは持たない」を改めた)。
/// サーバーの行(星空で読む列だけ)をそのまま JSON で持つ。embedding は持たない。
/// [hidden] は、講義かそのコースがゴミ箱にある講義の星(前回の同期で調べた値)。
class LocalGalaxyStars extends Table {
  TextColumn get userId => text()();
  TextColumn get id => text()();
  // サーバーの updated_at(この値が変わった星だけ取り直す)
  TextColumn get updatedAt => text()();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  TextColumn get rowJson => text()();

  @override
  Set<Column> get primaryKey => {userId, id};
}

/// 星空View の星雲・星座(galaxy_groups の写し)。仲間(galaxy_group_members)は [membersJson] にまとめて持つ。
class LocalGalaxyGroups extends Table {
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get updatedAt => text()();
  TextColumn get rowJson => text()();
  // [{"star_id": "...", "role": "core"}, ...]
  TextColumn get membersJson => text().withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {userId, id};
}

// ===== ローカルキャッシュファイルの容量管理 =====

/// R2からダウンロードしてローカルにキャッシュしたファイル(トランスクリプト/
/// トピック画像等)を、講義単位で容量管理できるように記録するテーブル。
/// ファイルシステムを毎回走査せずに済むよう、書き込み時にサイズを保存しておく。
class LocalCacheEntries extends Table {
  // 実体はstoragePath(例: "{uid}/{lectureId}/images/topic_1.jpg")をそのまま使う
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get lectureId => text()();

  TextColumn get localFilePath => text()();
  IntColumn get sizeBytes => integer()();

  DateTimeColumn get cachedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, userId};
}

// ===== 同期カーソル管理(全エンティティタイプ共通) =====

class LocalSyncCursors extends Table {
  TextColumn get userId => text()();
  // "lecture" / "fun_fact" / "review_card" / "course" / ...
  TextColumn get entityType => text()();

  // 前回pullで実際に取得した行のうち最大のupdated_at(wall-clockではない)
  DateTimeColumn get lastPulledAt => dateTime().nullable()();
  // 前回「全件Pull」を実行した時刻(セーフティネットの間隔判定用)
  DateTimeColumn get lastFullPulledAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {userId, entityType};
}

class LocalUserProfiles extends Table {
  TextColumn get id => text()(); // user_id
  TextColumn get username => text().nullable()();
  TextColumn get avatarUrl => text().nullable()();
  TextColumn get bio => text().nullable()();
  TextColumn get interests => text().nullable()();
  TextColumn get futureGoals => text().nullable()();
  TextColumn get metadataJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}


/// 開発者へ送る前のエラーレポートを溜めておくキュー。
///
/// なぜ[LocalOutbox]を使わないか:
///   1. Outboxは entityType/entityId を手掛かりに、push時点でLocal*テーブル
///      から毎回payloadを組み直す設計。エラーは「その瞬間のスナップショット」
///      であり、後から読み直せる実体が無いので噛み合わない。
///   2. OutboxSyncServiceはメンテナンス中・強制アップデート中にpushを止める。
///      そこは**最もエラーを知りたい時間帯**なので、止まってはいけない。
///
/// 1行 = 1 fingerprint。同じ失敗が連続しても行は増えず[occurrenceCount]が
/// 増えるだけなので、「1秒間に何十行」のエラー嵐でもDBは1行しか使わない。
class LocalErrorReports extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 同じ原因をまとめる指紋([AppError.fingerprint])。
  TextColumn get fingerprint => text()();

  /// ユーザーに見せた参照コード(`ERR-7K2M9Q`)。問い合わせとの突合に使う。
  TextColumn get refCode => text()();

  TextColumn get code => text()();
  TextColumn get origin => text()();

  /// [AppError]本体 + 端末コンテキスト(画面・アプリ版・OS等)のJSON。
  TextColumn get payloadJson => text()();

  /// この行が代表している発生回数。嵐はここに集約される。
  IntColumn get occurrenceCount => integer().withDefault(const Constant(1))();

  DateTimeColumn get firstSeenAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastSeenAt => dateTime().withDefault(currentDateAndTime)();

  /// 送信リトライ管理(LocalOutbox / LocalUploadJobs と同じパターン)。
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  BoolColumn get givenUp => boolean().withDefault(const Constant(false))();
}

@DriftDatabase(
  tables: [
    LocalOutbox,
    LocalLectures,
    LocalLectureAssets,
    LocalUploadJobs,
    LocalCourses,
    LocalCourseAttributes,
    LocalAnnouncements,
    LocalLectureMoments,
    LocalAsrModels,
    LocalFunFacts,
    LocalReviewCards,
    LocalDeepNotes,
    LocalKeywords,
    LocalLectureTopics,
    LocalTopicMaps,
    LocalSyncCursors,
    LocalCacheEntries,
    LocalUserProfiles,
    LocalErrorReports,
    LocalChatThreads,
    LocalChatMessages,
    LocalGalaxyStates,
    LocalGalaxyStars,
    LocalGalaxyGroups,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// テスト用。`NativeDatabase.memory()`などを渡してファイルを作らずに使う。
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 30;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(localLectures);
        await m.createTable(localLectureAssets);
        await m.createTable(localUploadJobs);
      }
      if (from < 3) {
        // バージョン3: owner_id → user_id カラム変更（開発中のため全削除）
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 4) {
        // バージョン4: folder_id → course_id 変更、LocalLectureFolders 削除
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 5) {
        // バージョン5: LocalLectures に whisperContext カラム追加
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 6) {
        // バージョン6: LocalLectures に titleGenerated カラム追加
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 7) {
        // バージョン7: オフライン優先化に向けたスキーマ再設計。
        // Courses/CourseAttributes/Announcements/FunFacts/ReviewCards/
        // DeepNotes/Keywords/LectureTopics/TopicMaps/SyncCursors を追加し、
        // LocalLectures.lastSyncError(未使用カラム)を削除。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 8) {
        // バージョン8: ローカルキャッシュの容量管理に向けて
        // LocalLectures に lastAccessedAt/isPinned を追加し、
        // LocalCacheEntries(R2キャッシュファイルのサイズ追跡)を新設。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 9) {
        // バージョン9: Outboxの汎用化。attemptCount/lastError/nextRetryAt/
        // givenUpを追加し、payloadJsonをnullableに変更(push時に最新のローカル
        // 行から再構築する自己修復設計に変更したため)。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 10) {
        // バージョン10: FunFactのLike/Dislikeをローカルファースト化するため
        // LocalFunFacts.reaction を追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 11) {
        // バージョン11: LocalAnnouncements/LocalLectureTopicsのstartSid/endSidが
        // 誤ってIntColumnになっていたのをTextColumnに修正(SIDは"S042"のような
        // 文字列参照でSupabase側もtext型)。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 12) {
        // バージョン12: 講義詳細ページのオフライン化に向けてLocalLecturesに
        // summary/audioPath/metadataJsonを追加。Supabase側にupdated_at自動更新
        // トリガーが整備されたため、LocalFunFacts/LocalReviewCards/LocalDeepNotes
        // にもupdatedAtを追加し、差分Pullをupdated_at基準に統一。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 13) {
        // バージョン13: TopicMapをオフライン優先化するため、LocalTopicMapsに
        // isStale(「Recreate Topic Map」表示の判定用)を追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 14) {
        // バージョン14: Lecture削除/Course間移動時のTopic Map stale化(mark-stale)を
        // Outbox経由の確実な配送に変更するため、LocalLecturesに
        // topicMapMovePending/pendingTopicMapStaleCourseIdを追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 15) {
        // バージョン15: ReviewCards/DeepNotesにLike/Dislike/Saveをローカル
        // ファースト化するため、LocalReviewCards/LocalDeepNotesにmetadataJson
        // (reaction/savedを格納するjsonb相当)を追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 16) {
        // バージョン16: LocalUserProfiles を追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 17) {
        // バージョン17: LocalLectures に autoStartAnalysis を追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 18) {
        // バージョン18: LocalLectures に isRealtime を追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 19) {
        // バージョン19: 録音中のリアクション/メモ用に LocalLectureMoments を追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 20) {
        // バージョン20: オンデバイスASR(sherpa_onnx)のモデルキャッシュ管理用に
        // LocalAsrModels を追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 21) {
        // バージョン21: LocalAsrModelsのキーをlanguageCode(生の言語コード)から
        // groupKey(modelIdそのもの、共有アセットは_vad/_whisper疑似コード)に
        // 変更し、ja/ko/yueのような同一モデルの重複ダウンロード/状態管理を
        // 1本化。あわせてlastUsedAt(LRU退避用の最終使用時刻)を追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
        // 旧キー(言語コード名)で展開されていたasr_models/配下のディレクトリは
        // 二度と参照されなくなるため、ベストエフォートで丸ごと削除しておく。
        try {
          final supportDir = await getApplicationSupportDirectory();
          final asrModelsDir = Directory(p.join(supportDir.path, 'asr_models'));
          if (await asrModelsDir.exists()) {
            await asrModelsDir.delete(recursive: true);
          }
        } catch (_) {
          // 削除に失敗しても致命的ではない(次回ensureModelReadyが再ダウンロード
          // する際にキー名が変わっているので単に無駄なディスク容量が残るだけ)。
        }
      }
      if (from < 22) {
        // バージョン22: 録音言語(recordingLanguage)とコンテンツ生成言語
        // (displayLanguage)をSupabase側と同じくlectures行に持たせるため、
        // LocalLecturesに両カラムを追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 23) {
        // バージョン23: LocalKeywords に metadataJson カラムを追加。
        for (final table in allTables) {
          await m.drop(table);
        }
        await m.createAll();
      }
      if (from < 24) {
        // バージョン24: LocalLectureAssets に endTime を追加(Recording Recovery
        // がクラッシュ/キル後にmaster_audio.rawからテールチャンクを正しい
        // バイト位置で切り出すために必要)。
        //
        // ★ ここから先、drop-all方式をやめる。理由: これまでの全バージョンは
        // 「Supabaseから再Pullできるデータしかローカルに無い」前提でdrop-all
        // していたが、Recording Recoveryが対象にする孤児講義(syncStatus:
        // 'local_only')はサーバーに実体が無く、drop-allすると復旧対象ごと
        // 消えてしまう。以後のスキーマ変更は addColumn/createTable 等の
        // 非破壊マイグレーションで行うこと。
        await _addColumnIfMissing(m, localLectureAssets, localLectureAssets.endTime);
      }
      if (from < 25) {
        // バージョン25: LocalLectures に creditsUsed を追加
        await _addColumnIfMissing(m, localLectures, localLectures.creditsUsed);
      }
      if (from < 26) {
        // バージョン26: LocalErrorReports を新設(開発者へのエラー報告キュー)。
        // 新テーブルの追加なので既存データには一切触れない。
        await m.createTable(localErrorReports);
      }
      if (from < 27) {
        // バージョン27: AIチャットの表示用キャッシュ(LocalChatThreads / LocalChatMessages)を新設。
        // 新テーブルの追加なので既存データには一切触れない。
        await m.createTable(localChatThreads);
        await m.createTable(localChatMessages);
      }
      if (from < 28) {
        // バージョン28: Learning Galaxy の集めた星の数(LocalGalaxyStates)を新設。
        // 新テーブルの追加なので既存データには一切触れない。
        await m.createTable(localGalaxyStates);
      }
      if (from < 29) {
        // バージョン29: 銀河ページの「これまでの活動」を最後に取った値を持つ列を追加(開いたときに通信を待たず出すため)。
        // どちらも null 可の列の追加なので、既存の行には触れない。
        await m.addColumn(localGalaxyStates, localGalaxyStates.activityStatsJson);
        await m.addColumn(localGalaxyStates, localGalaxyStates.activityCountedAt);
      }
      if (from < 30) {
        // バージョン30: 星空View の星と星雲・星座の写し(LocalGalaxyStars / LocalGalaxyGroups)を新設。
        // 新テーブルの追加なので既存データには一切触れない。
        await m.createTable(localGalaxyStars);
        await m.createTable(localGalaxyGroups);
      }
    },
  );

  // --- Error Reports (開発者へのエラー報告キュー) ---

  /// エラー1件をキューに積む。
  ///
  /// 同じ[fingerprint]の未送信行が既にあれば、**新しい行は作らず**
  /// occurrenceCount を増やして lastSeenAt を更新する。これがエラー嵐に
  /// 対するDB側の防波堤(ローカルDBに残る行は指紋ごとに1行だけ)。
  ///
  /// [refCode]は最初に積まれたものを保つ — ユーザーが画面で見たコードと、
  /// あとで届くレポートのコードを一致させたいため。
  Future<void> enqueueErrorReport({
    required String fingerprint,
    required String refCode,
    required String code,
    required String origin,
    required String payloadJson,
    bool coalesce = true,
  }) async {
    final existing = !coalesce ? null : await (select(localErrorReports)
          ..where((t) => t.fingerprint.equals(fingerprint) & t.givenUp.equals(false))
          ..limit(1))
        .getSingleOrNull();

    if (existing != null) {
      await (update(localErrorReports)..where((t) => t.id.equals(existing.id))).write(
        LocalErrorReportsCompanion(
          occurrenceCount: Value(existing.occurrenceCount + 1),
          lastSeenAt: Value(DateTime.now()),
          // 最新の payload に差し替える(直近の状況の方が診断に使えるため)
          payloadJson: Value(payloadJson),
        ),
      );
      return;
    }

    await into(localErrorReports).insert(
      LocalErrorReportsCompanion.insert(
        fingerprint: fingerprint,
        refCode: refCode,
        code: code,
        origin: origin,
        payloadJson: payloadJson,
      ),
    );
  }

  /// 送信可能なレポートを取り出す(バックオフ待ちと諦め済みは除く)。
  Future<List<LocalErrorReport>> dequeuePendingErrorReports({int limit = 50}) {
    final now = DateTime.now();
    return (select(localErrorReports)
          ..where((t) =>
              t.givenUp.equals(false) &
              (t.nextRetryAt.isNull() | t.nextRetryAt.isSmallerOrEqualValue(now)))
          ..orderBy([(t) => OrderingTerm(expression: t.firstSeenAt)])
          ..limit(limit))
        .get();
  }

  /// 未送信のレポート件数。UIの「通知済み / オンライン復帰時に通知します」の
  /// 出し分けに使う。
  Future<int> countPendingErrorReports() async {
    final rows = await (select(localErrorReports)
          ..where((t) => t.givenUp.equals(false)))
        .get();
    return rows.length;
  }

  Future<void> deleteErrorReportIds(List<int> ids) async {
    if (ids.isEmpty) return;
    await (delete(localErrorReports)..where((t) => t.id.isIn(ids))).go();
  }

  /// 送信失敗を記録する。指数バックオフ(1分→上限1時間)、10回で諦める。
  ///
  /// 諦めた行を削除しないのは、エラー報告自体が届かない状況そのものが
  /// 診断材料になるため(次回オンライン時に givenUp 件数だけ同送する)。
  Future<void> recordErrorReportFailure(int id) async {
    final row = await (select(localErrorReports)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;

    final attempt = row.attemptCount + 1;
    final backoffSeconds = (60 * (1 << (attempt - 1).clamp(0, 6))).clamp(60, 3600);

    await (update(localErrorReports)..where((t) => t.id.equals(id))).write(
      LocalErrorReportsCompanion(
        attemptCount: Value(attempt),
        nextRetryAt: Value(DateTime.now().add(Duration(seconds: backoffSeconds))),
        givenUp: Value(attempt >= 10),
      ),
    );
  }

  /// 溜まりすぎたキューを刈る。端末が長期間オフラインでも、ディスクと
  /// 送信時の帯域が無制限に膨らまないようにするための上限。
  Future<void> pruneErrorReports({int maxRows = 200, Duration maxAge = const Duration(days: 3)}) async {
    final cutoff = DateTime.now().subtract(maxAge);
    await (delete(localErrorReports)..where((t) => t.firstSeenAt.isSmallerThanValue(cutoff))).go();

    final rows = await (select(localErrorReports)
          ..orderBy([(t) => OrderingTerm(expression: t.lastSeenAt, mode: OrderingMode.desc)]))
        .get();
    if (rows.length > maxRows) {
      await deleteErrorReportIds(rows.sublist(maxRows).map((r) => r.id).toList());
    }
  }

  /// `Migrator.addColumn`のラッパー。まれに(開発中のホットリスタート等で)
  /// ADD COLUMN自体は成功したのにDrift内部のuser_version更新がそこまで
  /// 到達せず、次回起動時に同じマイグレーションステップが再実行されて
  /// "duplicate column name"で毎回失敗し続ける(起動不能になる)ことがある。
  /// そのケースを自己修復できるよう、既にカラムが存在するエラーだけ無視する。
  Future<void> _addColumnIfMissing(Migrator m, TableInfo table, GeneratedColumn column) async {
    try {
      await m.addColumn(table, column);
    } catch (e) {
      if (!e.toString().contains('duplicate column name')) rethrow;
    }
  }

  // --- User Profiles ---

  Stream<LocalUserProfile?> watchUserProfile(String id) {
    return (select(
      localUserProfiles,
    )..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<LocalUserProfile?> getUserProfile(String id) {
    return (select(
      localUserProfiles,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> upsertUserProfile(LocalUserProfilesCompanion companion) async {
    await into(localUserProfiles).insertOnConflictUpdate(companion);
  }

  // --- Lectures ---

  Stream<List<LocalLecture>> watchLectures(String userId, String? courseId) {
    final query = select(localLectures)
      ..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm(
          expression: t.lectureDatetime,
          mode: OrderingMode.desc,
        ),
      ]);

    if (courseId == null) {
      query.where((t) => t.courseId.isNull());
    } else {
      query.where((t) => t.courseId.equals(courseId));
    }

    return query.watch();
  }

  /// コースの講義を、一覧表示と同じ授業日の新しい順で[limit]件(ID)。
  Future<List<String>> getRecentLectureIdsForCourse(
    String userId,
    String courseId, {
    required int limit,
  }) {
    return (select(localLectures)
          ..where((t) =>
              t.userId.equals(userId) &
              t.courseId.equals(courseId) &
              t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm(
              expression: t.lectureDatetime,
              mode: OrderingMode.desc,
            ),
          ])
          ..limit(limit))
        .map((r) => r.id)
        .get();
  }

  /// コースの有無に関わらず、ユーザーの全レクチャーを横断して監視する。
  /// （オンボーディング完了判定など「1件でも録音済みか」を見たい場合に使う）
  Stream<List<LocalLecture>> watchAllLectures(String userId) {
    final query = select(localLectures)
      ..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm(
          expression: t.lectureDatetime,
          mode: OrderingMode.desc,
        ),
      ]);
    return query.watch();
  }

  /// ユーザーの全コースを監視する
  Stream<List<LocalCourse>> watchCourses(String userId) {
    final query = select(localCourses)
      ..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
      ]);
    return query.watch();
  }

  /// コース紐付け用のアトリビュート(年度/学期/科目/学校/担当教員)を
  /// タイプを問わず横断して監視する。呼び出し側でattributeTypeごとに
  /// フィルタする(Course一覧表示側でid→表示名を引く用途と、
  /// 作成フォームの候補一覧表示の両方から使うため)。
  Future<List<LocalCourseAttribute>> getAllCourseAttributes(String userId) {
    return (select(
      localCourseAttributes,
    )..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())).get();
  }

  Stream<List<LocalCourseAttribute>> watchCourseAttributesByType(
    String userId,
    String attributeType,
  ) {
    final query = select(localCourseAttributes)
      ..where(
        (t) =>
            t.userId.equals(userId) &
            t.attributeType.equals(attributeType) &
            t.deletedAt.isNull(),
      )
      ..orderBy([(t) => OrderingTerm(expression: t.attributeName)]);
    return query.watch();
  }

  /// ユーザーの全キーワードを監視する（Activity Records/Saved機能用）
  Stream<List<LocalKeyword>> watchAllKeywords(String userId) {
    final query = select(localKeywords)
      ..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
      ]);
    return query.watch();
  }

  /// キーワードのメタデータ(saved等)を更新する
  Future<void> updateKeywordMetadata({
    required String id,
    required String userId,
    String? metadataJson,
  }) async {
    final now = DateTime.now().toUtc();
    await (update(
      localKeywords,
    )..where((t) => t.id.equals(id) & t.userId.equals(userId))).write(
      LocalKeywordsCompanion(
        metadataJson: Value(metadataJson),
        updatedAt: Value(now),
      ),
    );
  }

  /// キーワードの名称および説明を更新する
  Future<void> updateKeywordContent({
    required String id,
    required String userId,
    required String keyword,
    String? definition,
  }) async {
    final now = DateTime.now().toUtc();
    await (update(
      localKeywords,
    )..where((t) => t.id.equals(id) & t.userId.equals(userId))).write(
      LocalKeywordsCompanion(
        keyword: Value(keyword),
        definition: Value(definition ?? ''),
        updatedAt: Value(now),
      ),
    );
  }

  /// 講義詳細ページ用。単一講義をIDで監視する(以前はSupabase Realtimeで
  /// 直接ストリーミングしていたが、Realtimeが有効化されていなかったため
  /// 実質更新を受け取れていなかった。ローカルDB経由でオフライン優先に統一する)。
  ///
  /// Driftの.watch()はテーブルへの書き込みがあるたびに(このidの行の値が
  /// 実際に変わっていなくても)無条件に再emitするため、.distinct()が無いと
  /// 「無関係な講義への書き込み」だけでこのStreamが再発火し、それをwatchして
  /// いるlectureStateProviderが無駄にAsyncLoadingへ明滅し、LectureViewerPage
  /// 側のウィジェット再構築(→usePipelineRevealSyncの既読状態リセット→
  /// 無限re-pullループ)を引き起こしていた。LocalLectureは自動生成data class
  /// で値等価な== が実装済みなので、.distinct()だけで安全に抑制できる。
  Stream<LocalLecture?> watchLectureById(String lectureId) {
    return (select(
      localLectures,
    )..where((t) => t.id.equals(lectureId))).watchSingleOrNull().distinct();
  }

  /// 指定された [userId] に属するチュートリアル講義行を取得する。
  Future<LocalLecture?> findTutorialLecture(String userId) async {
    final rows = await (select(
      localLectures,
    )..where((t) => t.userId.equals(userId))).get();

    for (final row in rows) {
      if (row.metadataJson == null) continue;
      try {
        final decoded = jsonDecode(row.metadataJson!);
        if (decoded is Map && decoded['is_tutorial'] == true) return row;
      } catch (_) {}
    }
    return null;
  }

  /// 指定された [lectureId] が「旧ローカル限定方式」のチュートリアル講義かを
  /// 判定する。
  ///
  /// チュートリアルには2種類ある:
  /// - 旧方式: `is_tutorial: true`だがSupabaseには一度も存在しない
  ///   (syncStatusが常に'local_only'のまま)。既存ユーザー向けにこのまま
  ///   残り続ける。
  /// - 新方式: `/seed-tutorial`がSupabaseへ実際に作成し、Pull同期で
  ///   ローカルへ落ちてくる(syncStatusは'synced')。本物の講義と同じくOutbox
  ///   pushの対象にしてよい。
  ///
  /// この2つを`is_tutorial`だけで区別すると新方式まで巻き込んでpushを止めて
  /// しまうため、`syncStatus == 'local_only'`も併せて見る必要がある。
  Future<bool> isLegacyLocalOnlyTutorialLecture(String? lectureId) async {
    if (lectureId == null || lectureId.isEmpty) return false;
    final lecture = await (select(
      localLectures,
    )..where((t) => t.id.equals(lectureId))).getSingleOrNull();
    if (lecture == null || lecture.metadataJson == null) return false;
    if (lecture.syncStatus != 'local_only') return false;
    try {
      final decoded = jsonDecode(lecture.metadataJson!);
      return decoded is Map && decoded['is_tutorial'] == true;
    } catch (_) {
      return false;
    }
  }

  // --- Outbox ---

  /// [payloadJson]は基本的に不要(OutboxPushHandlerがpush実行時に対応する
  /// Local*テーブルの最新行から都度payloadを組み立てる)。指定しなくてよい。
  Future<void> enqueueOutbox({
    required String entityType,
    required String entityId,
    required String op,
    String? payloadJson,
  }) async {
    await into(localOutbox).insert(
      LocalOutboxCompanion.insert(
        entityType: entityType,
        entityId: entityId,
        op: op,
        payloadJson: Value(payloadJson),
      ),
    );
  }

  Future<List<LocalOutboxData>> dequeueBatch({int limit = 50}) async {
    return (select(localOutbox)
          ..orderBy([
            (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
          ])
          ..limit(limit))
        .get();
  }

  /// 自動リトライ対象の行(ギブアップしておらず、バックオフ待ち時間を過ぎた)
  /// を古い順に取得する。
  Future<List<LocalOutboxData>> dequeuePendingOutbox({int limit = 50}) async {
    final now = DateTime.now().toUtc();
    return (select(localOutbox)
          ..where(
            (t) =>
                t.givenUp.equals(false) &
                (t.nextRetryAt.isNull() |
                    t.nextRetryAt.isSmallerThanValue(now)),
          )
          ..orderBy([
            (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
          ])
          ..limit(limit))
        .get();
  }

  /// Outbox行のPush失敗を記録する。指数バックオフ(30秒→上限5分)で
  /// [nextRetryAt]を設定し、[maxAttempts]を超えたら削除せず`givenUp`にする
  /// (診断・手動リカバリのためデータは残す)。
  Future<void> recordOutboxFailure(
    int id,
    String error, {
    int maxAttempts = 10,
  }) async {
    final row = await (select(
      localOutbox,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return;

    final nextAttempt = row.attemptCount + 1;

    if (nextAttempt >= maxAttempts) {
      await (update(localOutbox)..where((t) => t.id.equals(id))).write(
        LocalOutboxCompanion(
          attemptCount: Value(nextAttempt),
          lastError: Value(error),
          givenUp: const Value(true),
        ),
      );
      return;
    }

    const maxBackoffSeconds = 5 * 60;
    final delaySeconds = min(
      30 * pow(2, nextAttempt - 1).toInt(),
      maxBackoffSeconds,
    );
    final nextRetryAt = DateTime.now().toUtc().add(
      Duration(seconds: delaySeconds),
    );

    await (update(localOutbox)..where((t) => t.id.equals(id))).write(
      LocalOutboxCompanion(
        attemptCount: Value(nextAttempt),
        lastError: Value(error),
        nextRetryAt: Value(nextRetryAt),
      ),
    );
  }

  Future<void> deleteOutboxIds(List<int> ids) async {
    await (delete(localOutbox)..where((t) => t.id.isIn(ids))).go();
  }

  /// 全Outbox行のリトライ状態(バックオフ待ち・ギブアップ)を解除し、次のpushで
  /// 必ず1回試行されるようにする。
  ///
  /// [dequeuePendingOutbox]は`givenUp`と「nextRetryAtが未来」の行を除外するため、
  /// それらは放置すると二度と送信されない。サインアウト直前のように「これが
  /// 最後の送信機会」という場面ではリトライ枠を無視して全部試したい。
  /// 送り先が既に無い行(参照先のローカル行が消えている等)は各Pushハンドラが
  /// 「送るものが無い」と畳んでOutboxから消えるため、この解除はゴミ行の掃除も兼ねる。
  Future<int> resetOutboxRetryState() async {
    return (update(localOutbox)..where(
          (t) => t.givenUp.equals(true) | t.nextRetryAt.isNotNull(),
        ))
        .write(
          const LocalOutboxCompanion(
            givenUp: Value(false),
            nextRetryAt: Value(null),
          ),
        );
  }

  Future<void> deleteAllOutbox() async {
    await delete(localOutbox).go();
  }

  Future<int> getLocalLecturesCount(String userId) async {
    final query = select(localLectures)
      ..where((t) => t.userId.equals(userId) & t.deletedAt.isNull());
    final list = await query.get();
    return list.length;
  }

  Future<int> getLocalFunFactsCount(String userId) async {
    final query = select(localFunFacts)
      ..where((t) => t.userId.equals(userId) & t.deletedAt.isNull());
    final list = await query.get();
    return list.length;
  }

  /// 指定entityTypeでギブアップしていないOutbox行のentityIdの集合を返す。
  /// Pull処理が、まだPushできていないローカルの変更をサーバーの古い値で
  /// 上書きしてしまわないようにするためのガード用。
  Future<Set<String>> getPendingOutboxEntityIds(String entityType) async {
    final rows =
        await (select(localOutbox)..where(
              (t) => t.entityType.equals(entityType) & t.givenUp.equals(false),
            ))
            .get();
    return rows.map((r) => r.entityId).toSet();
  }

  // --- Sync Cursors ---

  Future<LocalSyncCursor?> getSyncCursor(String userId, String entityType) {
    return (select(localSyncCursors)..where(
          (t) => t.userId.equals(userId) & t.entityType.equals(entityType),
        ))
        .getSingleOrNull();
  }

  /// 指定エンティティタイプのカーソルを更新する。
  /// [lastPulledAt] / [lastFullPulledAt] を省略した場合は既存値を保持する
  /// (差分Pullのみ実行した回はlastFullPulledAtを書き換えない、といった使い方を想定)。
  Future<void> upsertSyncCursor({
    required String userId,
    required String entityType,
    DateTime? lastPulledAt,
    bool updateLastPulledAt = true,
    DateTime? lastFullPulledAt,
    bool updateLastFullPulledAt = false,
  }) async {
    final current = await getSyncCursor(userId, entityType);
    await into(localSyncCursors).insertOnConflictUpdate(
      LocalSyncCursorsCompanion(
        userId: Value(userId),
        entityType: Value(entityType),
        lastPulledAt: updateLastPulledAt
            ? Value(lastPulledAt)
            : Value(current?.lastPulledAt),
        lastFullPulledAt: updateLastFullPulledAt
            ? Value(lastFullPulledAt)
            : Value(current?.lastFullPulledAt),
      ),
    );
  }

  // --- Lecture content freshness (講義ごとの子データ取得時刻) ---
  //
  // 講義1件ぶんの子データ(トピック/Deep Note/復習カード/キーワード/Fun Fact/
  // お知らせ)を最後にSupabaseから取り直した時刻を、SyncCursorsの
  // `lecture_content:<lectureId>`行のlastFullPulledAtに記録する
  // ([LectureContentSync]が24時間以内ならローカルをそのまま使う判定に使う)。
  // 専用テーブル/列を足すとスキーマ移行が要るため、意味が同じ既存の
  // 「この範囲を最後に全件取得した時刻」の器を流用している。

  static String lectureContentCursorKey(String lectureId) =>
      'lecture_content:$lectureId';

  /// [lectureIds]のうち、子データ取得時刻が記録されている講義の時刻を返す。
  Future<Map<String, DateTime>> getLectureContentFetchedAt(
    String userId,
    List<String> lectureIds,
  ) async {
    if (lectureIds.isEmpty) return const {};
    final keys = lectureIds.map(lectureContentCursorKey).toList();
    final rows = await (select(localSyncCursors)..where(
          (t) => t.userId.equals(userId) & t.entityType.isIn(keys),
        ))
        .get();
    const prefix = 'lecture_content:';
    return {
      for (final r in rows)
        if (r.lastFullPulledAt != null)
          r.entityType.substring(prefix.length): r.lastFullPulledAt!,
    };
  }

  Future<void> markLectureContentFetched(
    String userId,
    Iterable<String> lectureIds,
    DateTime fetchedAt,
  ) async {
    final companions = [
      for (final id in lectureIds)
        LocalSyncCursorsCompanion(
          userId: Value(userId),
          entityType: Value(lectureContentCursorKey(id)),
          lastPulledAt: const Value(null),
          lastFullPulledAt: Value(fetchedAt),
        ),
    ];
    if (companions.isEmpty) return;
    await batch((b) => b.insertAllOnConflictUpdate(localSyncCursors, companions));
  }

  // --- Lecture access / pin (キャッシュ容量管理用) ---

  /// 講義詳細を開いたタイミングで呼ぶ。LRU判定の基準時刻を更新する。
  Future<void> touchLectureAccessed(String lectureId) async {
    await (update(localLectures)..where((t) => t.id.equals(lectureId))).write(
      LocalLecturesCompanion(lastAccessedAt: Value(DateTime.now().toUtc())),
    );
  }

  Future<void> setLecturePinned(String lectureId, bool pinned) async {
    await (update(localLectures)..where((t) => t.id.equals(lectureId))).write(
      LocalLecturesCompanion(isPinned: Value(pinned)),
    );
  }

  // --- ASR model usage (LRU退避判定用) ---

  /// 指定groupKeyのASRモデルで実際にエンジンが起動成功したタイミングで呼ぶ。
  /// 行が存在しない(退避等で既に削除済み)場合は何もしない。
  Future<void> touchAsrModelUsed(String groupKey) async {
    await (update(
      localAsrModels,
    )..where((t) => t.groupKey.equals(groupKey))).write(
      LocalAsrModelsCompanion(lastUsedAt: Value(DateTime.now().toUtc())),
    );
  }

  Future<List<String>> getPinnedLectureIds(String userId) async {
    final rows = await (select(
      localLectures,
    )..where((t) => t.userId.equals(userId) & t.isPinned.equals(true))).get();
    return rows.map((r) => r.id).toList();
  }

  Future<List<LocalLecture>> getLecturesByIds(String userId, List<String> ids) {
    if (ids.isEmpty) return Future.value(const []);
    return (select(
      localLectures,
    )..where((t) => t.userId.equals(userId) & t.id.isIn(ids))).get();
  }

  Future<List<LocalLectureAsset>> getAssetsForLecture(String lectureId) {
    return (select(
      localLectureAssets,
    )..where((t) => t.lectureId.equals(lectureId))).get();
  }

  // --- 30日ハードデリート ---

  Future<List<LocalLecture>> getExpiredSoftDeletedLectures({
    required String userId,
    required DateTime olderThan,
  }) {
    return (select(localLectures)..where(
          (t) =>
              t.userId.equals(userId) &
              t.deletedAt.isNotNull() &
              t.deletedAt.isSmallerThanValue(olderThan) &
              t.syncStatus.equals('synced'),
        ))
        .get();
  }

  /// 講義本体とその関連データ(音声アセット/アップロードジョブ/キャッシュ/
  /// コンテンツキャッシュ各種)をまとめて物理削除する。ファイル実体はこの
  /// メソッドの呼び出し側(LocalRetentionService)で事前に削除しておくこと。
  Future<void> hardDeleteLectureCascade(String lectureId) async {
    await transaction(() async {
      await (delete(
        localLectureAssets,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(
        localUploadJobs,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(
        localCacheEntries,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(
        localLectureMoments,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(
        localFunFacts,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(
        localReviewCards,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(
        localDeepNotes,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(
        localKeywords,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(
        localLectureTopics,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(
        localAnnouncements,
      )..where((t) => t.lectureId.equals(lectureId))).go();
      await (delete(localLectures)..where((t) => t.id.equals(lectureId))).go();
    });
  }

  // --- ローカルキャッシュファイルの容量管理 ---

  Future<void> upsertCacheEntry({
    required String id,
    required String userId,
    required String lectureId,
    required String localFilePath,
    required int sizeBytes,
  }) async {
    await into(localCacheEntries).insertOnConflictUpdate(
      LocalCacheEntriesCompanion.insert(
        id: id,
        userId: userId,
        lectureId: lectureId,
        localFilePath: localFilePath,
        sizeBytes: sizeBytes,
      ),
    );
  }

  Future<void> deleteCacheEntry({
    required String id,
    required String userId,
  }) async {
    await (delete(
      localCacheEntries,
    )..where((t) => t.id.equals(id) & t.userId.equals(userId))).go();
  }

  Future<List<LocalCacheEntry>> getAllCacheEntries(String userId) {
    return (select(
      localCacheEntries,
    )..where((t) => t.userId.equals(userId))).get();
  }

  Future<List<LocalCacheEntry>> getCacheEntriesForLecture(
    String userId,
    String lectureId,
  ) {
    return (select(localCacheEntries)..where(
          (t) => t.userId.equals(userId) & t.lectureId.equals(lectureId),
        ))
        .get();
  }

  /// 講義のキャッシュ(R2キャッシュファイルの記録)と、キャッシュ済みコンテンツ
  /// (FunFacts等、将来pull実装が入った時のため先取りで対応)を削除する。
  /// 講義本体(LocalLectures行)は消さない — 一覧に軽量メタデータとして残す。
  Future<void> deleteCacheEntriesForLecture({
    required String userId,
    required String lectureId,
  }) async {
    await transaction(() async {
      await (delete(localCacheEntries)..where(
            (t) => t.userId.equals(userId) & t.lectureId.equals(lectureId),
          ))
          .go();
      await (delete(localFunFacts)..where(
            (t) => t.userId.equals(userId) & t.lectureId.equals(lectureId),
          ))
          .go();
      await (delete(localReviewCards)..where(
            (t) => t.userId.equals(userId) & t.lectureId.equals(lectureId),
          ))
          .go();
      await (delete(localDeepNotes)..where(
            (t) => t.userId.equals(userId) & t.lectureId.equals(lectureId),
          ))
          .go();
      await (delete(localKeywords)..where(
            (t) => t.userId.equals(userId) & t.lectureId.equals(lectureId),
          ))
          .go();
      await (delete(localLectureTopics)..where(
            (t) => t.userId.equals(userId) & t.lectureId.equals(lectureId),
          ))
          .go();
      // 子データを消したので「24時間以内に取得済み」の記録も消す。残すと、
      // 次に講義を開いた時に「新しいのでローカルを使う」と判定され、空の
      // ままになる。
      await (delete(localSyncCursors)..where(
            (t) =>
                t.userId.equals(userId) &
                t.entityType.equals(lectureContentCursorKey(lectureId)),
          ))
          .go();
    });
  }

  // --- Activity Records & Trash Helper Methods ---

  Stream<List<LocalReviewCard>> watchAllReviewCards(String userId) {
    return (select(
      localReviewCards,
    )..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())).watch();
  }

  Stream<List<LocalDeepNote>> watchAllDeepNotes(String userId) {
    return (select(
      localDeepNotes,
    )..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())).watch();
  }

  Stream<List<LocalFunFact>> watchAllFunFacts(String userId) {
    return (select(
      localFunFacts,
    )..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())).watch();
  }

  Stream<List<LocalAnnouncement>> watchAllAnnouncements(String userId) {
    return (select(
      localAnnouncements,
    )..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())).watch();
  }

  Stream<List<LocalLecture>> watchTrashLectures(String userId) {
    return (select(localLectures)
          ..where((t) => t.userId.equals(userId) & t.deletedAt.isNotNull())
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.deletedAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Stream<List<LocalAnnouncement>> watchTrashAnnouncements(String userId) {
    return (select(localAnnouncements)
          ..where((t) => t.userId.equals(userId) & t.deletedAt.isNotNull())
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.deletedAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Future<void> hardDeleteTrashLectures(String userId) async {
    await transaction(() async {
      // Find all lecture IDs in trash to cascade delete assets/caches
      final trashLectures = await (select(
        localLectures,
      )..where((t) => t.userId.equals(userId) & t.deletedAt.isNotNull())).get();

      for (final lecture in trashLectures) {
        await hardDeleteLectureCascade(lecture.id);
      }
    });
  }

  Future<void> hardDeleteCourseCascade(String courseId) async {
    await transaction(() async {
      // 配下の講義IDを取得してカスケード削除
      final lectures = await (select(
        localLectures,
      )..where((t) => t.courseId.equals(courseId))).get();
      for (final lecture in lectures) {
        await hardDeleteLectureCascade(lecture.id);
      }
      // コース本体を削除
      await (delete(localCourses)..where((t) => t.id.equals(courseId))).go();
    });
  }

  Future<void> hardDeleteTrashAnnouncements(String userId) async {
    await (delete(
      localAnnouncements,
    )..where((t) => t.userId.equals(userId) & t.deletedAt.isNotNull())).go();
  }

  Stream<List<LocalLectureTopic>> watchAllLectureTopics(String userId) {
    return (select(
      localLectureTopics,
    )..where((t) => t.userId.equals(userId) & t.deletedAt.isNull())).watch();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'lefture_local.sqlite'));
    return NativeDatabase(file);
  });
}
