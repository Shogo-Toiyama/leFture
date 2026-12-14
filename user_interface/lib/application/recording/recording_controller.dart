import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart' show User;
import 'package:lefture/core/services/audio_record/audio_chunker.dart';
import 'package:lefture/core/services/background_task.dart';
import 'package:lefture/core/services/audio_record/pcm_duration_utils.dart';
import 'package:lefture/core/services/plan_entitlement_cache.dart';
import 'package:lefture/application/recording/recovery/recording_finalize.dart';
import 'package:lefture/core/services/recording_preferences.dart';
import 'package:lefture/core/utils/dev_log.dart';
import 'package:lefture/application/errors/error_reporter.dart';
import 'package:lefture/application/recording/upload_trace.dart';
import 'package:lefture/infrastructure/supabase/supabase_client.dart';
import 'package:lefture/application/job/job_providers.dart';
import 'package:lefture/application/recording/recovery/recovery_providers.dart';
import 'package:lefture/application/sync/outbox_provider.dart';
import 'package:lefture/infrastructure/local_db/repositories/lecture_moment_repository_drift.dart';
import 'package:lefture/application/asr/asr_model_manager.dart';
import 'package:lefture/application/asr/live_asr_controller.dart';
import 'package:lefture/application/lecture/lecture_list_provider.dart';
import 'package:lefture/domain/entities/app_language.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/services/audio_record/audio_recorder_service.dart';
import '../../domain/plan_features.dart' as plan_features;
import '../../infrastructure/local_db/repositories/recording_repository_drift.dart';
import '../credit/credit_providers.dart';
import '../profile/display_language_controller.dart';
import 'recording_language_controller.dart';
import 'recording_state.dart';
import 'upload_manager.dart';

part 'recording_controller.g.dart';

/// Realtime文字起こしを許可する最低クレジット残高(表示クレジット単位)。
/// 録音自体はクレジット0でも常に可能。この制限はRealtime(継続的にWhisperへ
/// 送信し続ける、パイプライン中で最もコストのかかる処理)にのみ適用する。
///
/// 30 = 最安の講義tier(30分以内、60クレジット)の50% — /start-analysisの
/// MIN_BALANCE_RATIO_FOR_NEW_JOBと同じ考え方。これ単体で悪用(Realtimeだけ
/// ONにして録音し続け、講義分析は一切せず削除する使い方)を防げるわけでは
/// ないが、残高が実質0の状態でWhisperコストだけ無限に発生させることは防ぐ。
const int kMinCreditsForRealtimeTranscribe = 30;

/// 録音上限(秒)。バックエンドのMAX_RECORDING_SECONDS(3時間半)と同じ値を
/// ハードコードしている(値を変える時は両方直すこと)。到達したら録音を
/// 一時停止する(手動で一時停止ボタンを押したのと同じ挙動 — 録音自体を
/// 失わせないため、自動アップロードまでは進めない)。
const int kMaxRecordingSeconds = 210 * 60;

/// この秒数に達したら一度だけ警告を出す(3時間)。
const int kRecordingDurationWarningSeconds = 3 * 60 * 60;

/// [RecordingController.setRealtimeTranscribe]の結果。失敗した理由を呼び出し側
/// (UI)へ返し、必ずユーザーに見える形で伝えられるようにするためのもの。
/// 以前は理由を`errorMessage`へ書き込んでいたが、あれは`phase == error`の
/// ときしか描画されず、トグル操作時(idle)には何も出ないまま設定だけが
/// 元に戻る——という無言の失敗になっていた。
enum RealtimeToggleResult {
  ok,

  /// 録音中は変更できない。
  lockedWhileRecording,

  /// 現在のプランがRealtime Transcribeに対応していない(Max未満)。
  requiresUpgrade,

  /// クレジット残高が[kMinCreditsForRealtimeTranscribe]に満たない。
  insufficientCredits,

  /// プラン/クレジット情報を確認できなかった(オフライン・サーバー障害等)。
  unresolved,
}

/// Flutter内部では録音言語の「自動判定」を[kAutoDetectLanguageCode]という
/// 具体的な文字列コードとして扱う(通常の言語と同じ`String`型のまま、
/// オンデバイスWhisperのモデル選択などの既存コードに`String?`を波及させ
/// ないため)。一方DB/バックエンドは元々「未設定(null)なら自動判定」という
/// 規約で統一されているので、書き込み境界(ローカルDB/Supabase)でだけ
/// このコードをnullへ変換する。
String? _dbRecordingLanguage(String code) => code == kAutoDetectLanguageCode ? null : code;

/// PCM16bitデータから音量振幅 (0.0 〜 1.0) を算出する
double _calculatePcmAudioLevel(Uint8List data) {
  if (data.length < 2) return 0.0;
  final byteData = ByteData.sublistView(data);
  final sampleCount = data.length ~/ 2;
  if (sampleCount == 0) return 0.0;

  double sumSquares = 0.0;
  final step = sampleCount > 512 ? sampleCount ~/ 256 : 1;
  int count = 0;

  for (int i = 0; i < sampleCount; i += step) {
    final sample = byteData.getInt16(i * 2, Endian.little);
    final norm = sample / 32768.0;
    sumSquares += norm * norm;
    count++;
  }

  if (count == 0) return 0.0;
  final rms = math.sqrt(sumSquares / count);
  if (rms <= 0.0003) return 0.0;

  // 講義室の声に自然に反応する適度な感度ブースト
  final boosted = math.sqrt(rms) * 2.8;
  return boosted.clamp(0.0, 1.0);
}

/// コースとキーワードから Whisper 用コンテキスト文字列を生成する関数。
/// ★ 廃止: display_language のキーワードやフォーマット（"Course:", "Keywords:"）を
/// Whisper の initial_prompt に注入すると、無音区間でのハルシネーション（幻聴）や
/// 記号混入、リピートループを引き起こすため、常に空文字を返すように無効化。
/// 専門用語の表記揺れや誤認識の補正は後段の Sentence Review (LLM) が専任で行う。
Future<String> _buildWhisperContext({
  required String uid,
  required String courseId,
}) async {
  return '';
}

// dependencies: [] を明示することで、このproviderがdev_tools/のTestタブから
// ProviderScope(overrides: [...])で差し替え可能な「scoped provider」になる。
// 何もオーバーライドしなければ今まで通りルートの単一インスタンスとして動く。
@Riverpod(keepAlive: true, dependencies: [])
AudioRecorderService audioRecorderService(Ref ref) {
  final svc = AudioRecorderService();
  // ★ 調査用: 録音中にこのproviderが想定外に作り直されていないかを追う。
  // keepAlive:trueなので通常は録音セッション中に再生成されないはずだが、
  // もし何かのinvalidateで再生成されると、録音中の_masterSinkを持つ古い
  // インスタンスがdispose()され(=そのsinkがclose)、以降ChunkerからのGetterは
  // 新しい(何も開いていない)インスタンスを指してしまう。
  DevLog.add('🆕 [AudioRecorder] provider created new instance=${identityHashCode(svc)}');
  ref.onDispose(() {
    DevLog.add('♻️ [AudioRecorder] provider disposing instance=${identityHashCode(svc)}');
    svc.dispose();
  });
  return svc;
}

// audioRecorderServiceに依存していることを明示しないと、dev_tools/側で
// ProviderScopeを使ってaudioRecorderServiceProviderをオーバーライドしても
// このControllerには一切伝播しない(常にルートコンテナの本物のマイクを使う
// インスタンスを参照し続ける)。Riverpodの仕様上、これが必須。
// recordingRecoveryServiceにも依存していることを明示する(setActiveRecordingLectureId
// 呼び出しのため)。recordingRecoveryServiceProvider自身はaudioRecorderServiceにしか
// 依存しておらずRecordingControllerを参照し返さないので、循環にはならない
// (LectureControllerの時のような相互参照とは違う一方向の依存)。
@Riverpod(keepAlive: true, dependencies: [audioRecorderService, recordingRecoveryService])
class RecordingController extends _$RecordingController {
  StreamSubscription? _dbSubscription;
  Timer? _timer;
  AudioChunker? _chunker;
  StreamSubscription? _audioStreamSub;
  int _currentChunkIndex = 0;

  /// 録音開始時、[PlanEntitlementCache]を信用して楽観的にRealtimeで始めた
  /// 場合にセットされる、本物の権限確認(バックエンド問い合わせ)の未消費
  /// Future。実際に課金対象のアップロードが起きる直前([_confirmRealtimeBeforeFirstUpload])
  /// で一度だけ消費される。nullなら「楽観的に始めていない(そもそも
  /// Realtimeを使っていない、またはキャッシュが無く既にブロッキングで
  /// 確定済み)」ことを意味する。
  Future<RealtimeDowngradeReason?>? _pendingRealtimeEligibilityFuture;

  // 依存サービス
  RecordingRepositoryDrift get _repo => ref.read(recordingRepositoryDriftProvider);
  AudioRecorderService get _recorder => ref.read(audioRecorderServiceProvider);
  UploadManager get _uploadMgr => ref.read(uploadManagerProvider);
  LectureMomentRepositoryDrift get _momentRepo => ref.read(lectureMomentRepositoryDriftProvider);

  @override
  RecordingState build() {
    ref.onDispose(() {
      _dbSubscription?.cancel();
      _timer?.cancel();
    });

    // Preferences から保存済みの設定を読み込む
    final prefs = RecordingPreferences();
    return RecordingState.idle().copyWith(
      realtimeTranscribe: prefs.getRealtimeTranscribe(),
      autoStartAnalysis: prefs.getAutoStartAnalysis(),
    );
  }

  void _startWatchingLecture(String lectureId) {
    _dbSubscription?.cancel();
    _dbSubscription = _repo.watchLecture(lectureId).listen((localLecture) {
      state = state.copyWith(lecture: localLecture);
    });
  }

  // --- User Actions ---

  Future<void> toggleStartStopResume() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      state = state.copyWith(
        phase: RecordingPhase.error,
        errorMessage: 'You must be signed in to record.',
      );
      return;
    }

    // 1. Idle -> Start
    if (state.phase == RecordingPhase.idle) {
      await _startRecordingSession();
      return;
    }

    // 2. Recording -> Pause
    if (state.phase == RecordingPhase.recording) {
      await _pauseRecording(user);
      return;
    }

    // 3. Paused -> Resume
    if (state.phase == RecordingPhase.paused) {
      await _recorder.resume();
      _startTimer();

      // ★ Realtimeを使うか自体は録音開始時([_startRecordingSession])に
      // 一度だけ確定済み(state.realtimeTranscribe)。ここで権限を再判定しては
      // いけない——セッション途中でクレジットが減った等の理由で無言のまま
      // ON/OFFが切り替わると、DBのis_realtime・送信済みチャンク数と食い違う
      // 事故になる(2026-09-19に実際に発生)。ここで見るのはオンデバイス字幕
      // (Live ASR)のモデル有無だけ——これはRealtime可否とは別軸の懸念で、
      // モデルが無くてもサーバー側チャンク送信自体は続行する。
      if (state.realtimeTranscribe) {
        final recordingLanguage = ref.read(recordingLanguageControllerProvider);
        final modelManager = ref.read(asrModelManagerProvider.notifier);
        final modelState = modelManager.statusForLanguage(recordingLanguage);
        final modelUnavailable = modelState.status == AsrModelStatus.failed && !modelState.installed;
        if (!modelUnavailable) {
          // 一時停止で止めたLiveAsrControllerは再開のたびに新しいisolateを
          // 起動し内部タイムスタンプが0から数え直しになるため、これまでの
          // 経過秒数を渡して録音全体での位置を維持する(渡さないと再開後の
          // 字幕がサーバー側watermarkフィルタで全て消えてしまう)。
          ref.read(liveAsrControllerProvider.notifier).start(
                recordingLanguage,
                initialOffsetSec: state.elapsedSeconds.toDouble(),
                // 同じ録音セッションの続き。直前まで画面に出ていたオンデバイス
                // 字幕を一時停止のたびに消してしまわないようにする。
                preserveHistory: true,
              );
        }
      }

      state = state.copyWith(phase: RecordingPhase.recording);
      return;
    }
  }

  /// RecordingPageに入った瞬間に呼ぶ早期リクエスト。「授業が始まってしまった!」
  /// という時に録音開始がもたつかないよう、実際に録音ボタンを押すより前に
  /// 済ませておく。結果は呼び出し元(RecordingPage)に返すのみで、UI状態
  /// (RecordingPhaseなど)には反映しない——実際の可否判定・エラー表示は
  /// _startRecordingSession側の既存フローに任せる。
  /// 既にpermanentlyDenied/restrictedの場合、OSはもう二度とダイアログを
  /// 出さない(特にiOS)ので再プロンプトはせず、そのままステータスを返す。
  /// 呼び出し元はその場合、設定画面への誘導ダイアログを出す判断に使う。
  Future<PermissionStatus> requestMicPermissionEarly() async {
    final status = await Permission.microphone.status;
    if (status.isGranted || status.isPermanentlyDenied || status.isRestricted) return status;
    return Permission.microphone.request();
  }

  Future<void> _startRecordingSession() async {
    DevLog.add('[StartSession] 1/8 begin');
    final user = supabase.auth.currentUser;
    if (user == null) {
      state = state.copyWith(
        phase: RecordingPhase.error,
        errorMessage: 'You must be signed in to record.',
      );
      return;
    }

    DevLog.add('[StartSession] 2/8 requesting mic/notification permissions...');
    Map<Permission, PermissionStatus> statuses = await [
      Permission.microphone,
      Permission.notification,
    ].request();
    DevLog.add('[StartSession] 3/8 permission result: $statuses');

    if (statuses[Permission.microphone] != PermissionStatus.granted) {
      state = state.copyWith(
        phase: RecordingPhase.error,
        errorMessage: 'Microphone permission is required.',
      );
      return;
    }

    state = state.copyWith(phase: RecordingPhase.requestingPermission, clearErrorMessage: true);

    try {
      // ★ Realtime Transcribeが実際に使えるか(プラン/クレジット)は、講義行を
      // 作って DB に isRealtime を書き込むより前に確定させる。以前はこの判定を
      // createDraftLectureの後で行っていたため、DBには isRealtime=true と
      // 書かれたのに実際は1件もチャンクを送らない、という食い違いが起き、
      // バックエンドが届かないチャンクを永久に待ち続ける事故になった
      // (2026-09-19)。
      //
      // ただし本物の判定(_resolveRealtimeEligibility)はネットワーク往復を
      // 要するため、これを毎回ブロッキングで待つと「録音ボタンを押しても
      // マイクがすぐ起動しない」体験になる。そこで[PlanEntitlementCache]
      // (前回成功した/billing/summaryの端末控え)が楽観的に「使えそう」と
      // 言っている場合に限り、ここでは待たずに先へ進み、本物の判定は裏で
      // 並行して走らせる([_pendingRealtimeEligibilityFuture])。実際に
      // 課金対象のチャンクをアップロードする直前([_confirmRealtimeBeforeFirstUpload])
      // で必ず一度だけこの結果を確認し、キャッシュが誤っていればそこで
      // 初めてダウングレードする——その時点までチャンクは1件も送られて
      // いないため、安全に取り消せる。
      // キャッシュが無い/否定的な場合は賭けに出る理由が無いので、これまで
      // 通りここでブロッキングに確定させる。
      var effectiveRealtime = state.realtimeTranscribe;
      RealtimeDowngradeReason? downgradeReason;
      _pendingRealtimeEligibilityFuture = null;
      if (effectiveRealtime) {
        if (await _cachedOptimisticRealtimeEligible()) {
          _pendingRealtimeEligibilityFuture = _resolveRealtimeEligibility();
          DevLog.add('[StartSession] Realtime Transcribe starting optimistically from cache; confirming in background.');
        } else {
          downgradeReason = await _resolveRealtimeEligibility();
          if (downgradeReason != null) {
            effectiveRealtime = false;
            DevLog.add(
              '[StartSession] Realtime Transcribe downgraded before recording start: $downgradeReason',
            );
          }
        }
      }

      DevLog.add('[StartSession] 4/8 creating draft lecture...');
      final recordingLanguage = ref.read(recordingLanguageControllerProvider);
      final displayLanguage = ref.read(displayLanguageControllerProvider);
      final lectureId = await _repo.createDraftLecture(
        userId: user.id,
        presetCourseId: state.courseId,
        presetTitle: state.title.isNotEmpty ? state.title : null,
        autoStartAnalysis: state.autoStartAnalysis,
        isRealtime: effectiveRealtime,
        recordingLanguage: _dbRecordingLanguage(recordingLanguage),
        displayLanguage: displayLanguage,
      );
      DevLog.add('[StartSession] 5/8 draft lecture created: $lectureId');

      // コースが選択されていればWhisperコンテキストをフェッチして保存
      final courseId = state.courseId;
      if (courseId != null) {
        final context = await _buildWhisperContext(uid: user.id, courseId: courseId);
        if (context.isNotEmpty) {
          await _repo.saveWhisperContext(lectureId: lectureId, whisperContext: context);
        }
      }

      state = state.copyWith(
        currentLectureId: lectureId,
        realtimeTranscribe: effectiveRealtime,
        clearRealtimeDowngradeReason: true,
        realtimeDowngradeReason: downgradeReason,
      );
      _startWatchingLecture(lectureId);
      // Recording Recoveryの誤検出防止(このIDは今録音中なので孤児ではない)。
      // 理由はRecordingRecoveryService.setActiveRecordingLectureIdのコメントを参照。
      ref.read(recordingRecoveryServiceProvider).setActiveRecordingLectureId(lectureId);

      _currentChunkIndex = 0;

      _chunker = AudioChunker(
        onChunkReady: (Uint8List chunkData, double startTimeSec) async {
          // このセッションではRealtime Transcribeを使わない(ユーザーが
          // 最初からOFFにしていた、キャッシュ無しでダウングレード確定済み、
          // または本物の判定がここで初めてキャッシュの楽観を裏切った)。
          // チャンクは送らず、カウンタも進めない——このセッションは通常の
          // プレレコ経路(マスター音声のみ)として扱われ、expectedChunksは
          // 0のまま送られるため、カウンタを進める意味自体が無い。
          if (!await _confirmRealtimeBeforeFirstUpload()) {
            return;
          }

          // ★ awaitを挟む前に同期的に採番する: onChunkReadyはAudioChunkerから
          // awaitされずに呼ばれるため、チャンクが立て続けに来ると(15倍速テスト等)
          // 前のチャンクのFFmpegエンコード待ち中に次のチャンクのこのコールバックが
          // 走り出す。_currentChunkIndexの読み取り＋インクリメントがawaitの後だと、
          // 2つの異なるチャンクが同じsequenceIndexを取得してしまう競合状態になる。
          final chunkIndex = _currentChunkIndex++;
          DevLog.add('[Chunker] Chunk $chunkIndex is ready! Size: ${chunkData.length} (Start: ${startTimeSec}s)');

          final path = await _recorder.savePcmAsM4a(chunkData, lectureId);

          await _repo.attachAudioAndEnqueueUpload(
            userId: user.id,
            lectureId: lectureId,
            localPath: path,
            sequenceIndex: chunkIndex,
            startTime: startTimeSec,
            endTime: startTimeSec + chunkData.length / kMasterPcmBytesPerSecond,
          );

          _uploadMgr.tryProcessQueue();
        },
        onMasterDataReady: (Uint8List masterData) async {
          // ★ 調査用: このコールバックはAudioChunkerからawaitされずに呼ばれる
          // (fire-and-forget)ため、中で投げた例外は誰にも捕まらず「録音の
          // 途中から音声ファイルが伸びなくなる」のに何もログが残らない、
          // という壊れ方をしうる。原因調査のため一時的に全体をtry/catchし、
          // _recorderが録音開始時と同じインスタンスを指し続けているかも
          // 突き合わせられるようにログを残す。
          try {
            await _recorder.writeContinuousMasterData(masterData, lectureId);
            // マスター音声への追記と並行して、オンデバイスASRエンジンにも同じ
            // 生PCMを流し込む(Realtime Transcribe OFF、またはモデル未準備の
            // 場合はLiveAsrController側が何もしないので安全)。
            ref.read(liveAsrControllerProvider.notifier).acceptPcm16(masterData);
          } catch (e, st) {
            DevLog.add(
              '🔴 [StartSession] onMasterDataReady FAILED for lecture $lectureId '
              '(recorder instance=${identityHashCode(_recorder)}): $e\n$st',
            );
          }
        },
      );

      // オンデバイス字幕(Live ASR)は、このセッションでRealtime Transcribeが
      // 有効(effectiveRealtime)な場合のみ試みる。プラン/クレジット起因の
      // ダウングレードとは別軸の懸念であるため、モデルが無くてもeffectiveRealtime
      // 自体は変えない——サーバー側へのチャンク送信(文字起こし本体)は
      // 字幕の有無に関わらず続行する。
      if (effectiveRealtime) {
        final modelManager = ref.read(asrModelManagerProvider.notifier);
        final modelState = modelManager.statusForLanguage(recordingLanguage);
        // 手元にモデルが無く、かつ取得にも失敗している場合だけ「使えない」と
        // 見なす。オフラインでマニフェスト取得に失敗しただけ(モデルはある)
        // なら字幕はそのまま使える。
        final modelUnavailable = modelState.status == AsrModelStatus.failed && !modelState.installed;
        if (!modelUnavailable) {
          ref.read(liveAsrControllerProvider.notifier).start(recordingLanguage);
          // ダウンロード中/未確認のままでも録音自体はブロックしない
          // (LiveAsrController側がダウンロード完了を検知して自動的に
          // 再試行してくれるが、それまでは字幕が出ないことをここで一言
          // 知らせておく)。
          if (!modelState.installed) {
            DevLog.add('[StartSession] ASR model still downloading for "$recordingLanguage" — captions will start once ready.');
            state = state.copyWith(
              transientNotice: 'Speech model is still downloading — live captions will start once it\'s ready.',
            );
          }
        } else {
          DevLog.add(
            '[StartSession] On-device captions unavailable for "$recordingLanguage" (model not ready); realtime chunk upload continues normally.',
          );
        }
      }

      // マスター音声の継続エンコード(named pipe + fragmented MP4)を、マイクを
      // 起動するより先に開始する。ffmpegが読み手としてpipeを開いて待っている
      // 状態を作ってから書き込みを始めないと、後続の書き込みがブロックする。
      DevLog.add('[StartSession] 5.5/8 starting continuous master encode...');
      await _recorder.startContinuousMasterEncode(lectureId);

      DevLog.add('[StartSession] 6/8 calling _recorder.startStream()...');
      final audioStream = await _recorder.startStream();
      DevLog.add('[StartSession] 7/8 _recorder.startStream() returned, subscribing...');

      _audioStreamSub = audioStream.listen(
        (data) {
          _chunker!.processAudioStream(data);
          final level = _calculatePcmAudioLevel(data);
          state = state.copyWith(audioLevel: level);
        },
        onError: (Object e, StackTrace st) {
          DevLog.add('🔴 [StartSession] audioStream error: $e\n$st');
        },
      );

      _startTimer();
      state = state.copyWith(phase: RecordingPhase.recording);
      DevLog.add('[StartSession] 8/8 recording phase active');

    } catch (e, st) {
      DevLog.add('🔴 [StartSession] failed: $e\n$st');
      // startRecordingSession()の途中でLiveAsrController.start()が既に(あるいは
      // まだ非同期で)呼ばれている可能性がある。ここでstop()しておかないと、
      // ロード済みのモデル/isolateがどこからもdisposeされないまま、
      // RecordingController/LiveAsrControllerがkeepAliveなので
      // アプリを完全に再起動するまでメモリに残り続けてしまう。
      await ref.read(liveAsrControllerProvider.notifier).stop();
      state = state.copyWith(phase: RecordingPhase.error, errorMessage: 'Failed to start: $e');
    }
  }

  /// エラー画面から復帰するための操作。録音を開始し直せる状態(idle)に戻す。
  Future<void> resetAfterError() async {
    if (state.phase != RecordingPhase.error) return;
    await ref.read(liveAsrControllerProvider.notifier).stop();
    state = state.copyWith(phase: RecordingPhase.idle, clearErrorMessage: true);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final nextElapsed = state.elapsedSeconds + 1;
      DevLog.add('[Timer] Tick: $nextElapsed (Phase: ${state.phase})');

      if (nextElapsed >= kMaxRecordingSeconds) {
        state = state.copyWith(elapsedSeconds: nextElapsed);
        // 一時停止ボタンを押したのと同じ挙動にするだけ(録音自体は失わせない)。
        // タイマー自体は_pauseRecording内の_timer?.cancel()で止まる。
        unawaited(_pauseForDurationLimit());
        return;
      }

      state = state.copyWith(elapsedSeconds: nextElapsed);
    });
  }

  /// マイク一時停止・オンデバイスASR停止・末尾チャンクのフラッシュ&アップロードを
  /// まとめて行い、phaseをpausedに遷移させる。toggleStartStopResumeの手動一時停止と
  /// [_pauseForDurationLimit](録音上限到達時の自動一時停止)の両方から呼ばれる共通処理。
  Future<void> _pauseRecording(User user) async {
    await _recorder.pause();
    _timer?.cancel();

    // マイクからの音声供給が止まるだけでは、既に起動済みのオンデバイスASR
    // エンジン(モデルをロードした専用isolate)はメモリに常駐したままになって
    // しまう。一時停止中に発熱・電池消費が続く原因になるため、ここで明示的に
    // 止める(再開時に必要なら`start`し直す)。
    if (state.realtimeTranscribe) {
      await ref.read(liveAsrControllerProvider.notifier).stop();
    }

    // ★ onChunkReadyと同じゲートを通す: キャッシュを信用して楽観的に
    // 始めていた場合、ここが「実際にアップロードするかどうか」を初めて
    // 確定させる最初の機会になりうる(録音開始後すぐに一時停止された場合、
    // まだ1件もチャンクが来ていないことがあるため)。
    if (await _confirmRealtimeBeforeFirstUpload()) {
      final flushed = _chunker?.flush();
      if (flushed != null && flushed.data.isNotEmpty) {
        final path = await _recorder.savePcmAsM4a(flushed.data, state.currentLectureId!);

        await _repo.attachAudioAndEnqueueUpload(
          userId: user.id,
          lectureId: state.currentLectureId!,
          localPath: path,
          sequenceIndex: _currentChunkIndex,
          startTime: flushed.startTimeSec,
          endTime: flushed.startTimeSec + flushed.data.length / kMasterPcmBytesPerSecond,
        );
        _currentChunkIndex++;
      }
    } else {
      DevLog.add('[Pause] Realtime Transcribe is OFF, skipping chunk upload');
      _chunker?.flush(); // メモリ解放のためflushは呼ぶが結果は使わない
    }

    state = state.copyWith(phase: RecordingPhase.paused, audioLevel: 0.0);
  }

  /// 録音上限([kMaxRecordingSeconds])到達時に呼ばれる。既にpaused/idle等へ
  /// 遷移済み(タイマーのタイミングと手動操作が競合した等)なら何もしない。
  ///
  /// 理由の説明はtransientNotice(SnackBar、一度きりで数秒で消える)ではなく、
  /// RecordingPage側でelapsedSeconds/phaseを見て常時表示する警告バナーに任せる
  /// (授業中は画面を伏せていることが多く、一瞬で消えるSnackBarでは
  /// 気づけないため)。
  Future<void> _pauseForDurationLimit() async {
    if (state.phase != RecordingPhase.recording) return;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    await _pauseRecording(user);
  }

  Future<void> setAutoStartAnalysis(bool value) async {
    state = state.copyWith(autoStartAnalysis: value);
    // Preferences に保存
    await RecordingPreferences().setAutoStartAnalysis(value);

    final lecture = state.lecture;
    if (lecture != null) {
      await _repo.updateLectureAutoStartAnalysis(
        userId: lecture.userId,
        lectureId: lecture.id,
        autoStartAnalysis: value,
      );
    }
  }

  /// 現在のプラン・クレジット残高の両方でRealtimeが使える状態かを判定する。
  /// 使える場合はnull、使えない場合は理由を返す。
  ///
  /// 未取得(ロード中)ならここで一度だけ解決を待つ。それでも分からない
  /// (オフライン・サーバー障害等)場合は[RealtimeDowngradeReason.unresolved]
  /// を返して「使えない」扱いにする——「分からなければ許可」にすると、
  /// DBに書き込むisRealtimeと実際にチャンクを送るかどうかが食い違う事故に
  /// なるため(2026-09-19に実際に発生)。設定トグル([setRealtimeTranscribe])と
  /// 録音開始直前([_startRecordingSession])の両方がこれ1つだけを判定基準にする。
  Future<RealtimeDowngradeReason?> _resolveRealtimeEligibility() async {
    var summary = ref.read(creditSummaryProvider).asData?.value;
    if (summary == null) {
      try {
        // ★ タイムアウトを必ず設定する。無いと、サーバー障害等でこの
        // Futureが永久に解決しない場合、最初のチャンクのアップロードが
        // ([_confirmRealtimeBeforeFirstUpload]経由で)無期限に止まってしまう。
        summary = await ref
            .read(creditSummaryProvider.future)
            .timeout(const Duration(seconds: 30));
      } catch (e, st) {
        DevLog.add('⚠️ [Realtime] credit summary unavailable, treating Realtime as unavailable: $e\n$st');
        return RealtimeDowngradeReason.unresolved;
      }
    }
    if (!summary.hasFeature(plan_features.featureRealtimeTranscribe)) {
      return RealtimeDowngradeReason.requiresUpgrade;
    }
    if (!summary.hasAtLeastCredits(kMinCreditsForRealtimeTranscribe)) {
      return RealtimeDowngradeReason.insufficientCredits;
    }
    return null;
  }

  /// [PlanEntitlementCache]に基づき、録音開始の瞬間に「楽観的に」Realtimeを
  /// 使い始めてよさそうか。キャッシュはネットワーク応答を待たず端末内で
  /// 即座に返る——録音開始(マイク起動・字幕表示)を実際のバックエンド応答
  /// まで止めないために使う。ここでtrueが返っても、実際に課金対象の
  /// アップロードを許可したわけではない([_confirmRealtimeBeforeFirstUpload]
  /// が別途、本物の判定で確定させる)。
  Future<bool> _cachedOptimisticRealtimeEligible() {
    return PlanEntitlementCache().isOptimisticallyEligibleFor(
      plan_features.featureRealtimeTranscribe,
      minCredits: kMinCreditsForRealtimeTranscribe,
    );
  }

  /// このセッションでRealtime Transcribeを続けてよいかを確定させる。
  ///
  /// [_pendingRealtimeEligibilityFuture]が立っている(=キャッシュを信用して
  /// 楽観的に始めた)間は、実際に課金対象のアップロードが起きる**直前に
  /// 必ず一度だけ**このメソッドを呼び、本物の判定結果を待つ。キャッシュが
  /// 誤っていた(失効・改ざん等)場合はここで初めてダウングレードを確定させ、
  /// オンデバイス字幕も止め、バナーを出す——この時点まで実際のチャンクは
  /// 1件もWhisperへ送られていないため、無害に取り消せる。
  ///
  /// 一度消費すると[_pendingRealtimeEligibilityFuture]はnullに戻るため、
  /// 2回目以降の呼び出しは即座に[state.realtimeTranscribe]を返すだけになる
  /// (何度呼んでも安全)。呼び出し元は[_chunker]のonChunkReady・
  /// [_pauseRecording]の末尾フラッシュ・[upload]の最終チャンクフラッシュの
  /// 3箇所——いずれも「これから実際にアップロードするかどうか」を決める
  /// 直前に呼ぶこと。
  Future<bool> _confirmRealtimeBeforeFirstUpload() async {
    final pending = _pendingRealtimeEligibilityFuture;
    if (pending == null) return state.realtimeTranscribe;
    _pendingRealtimeEligibilityFuture = null;
    final reason = await pending;
    if (reason == null) return true;
    DevLog.add(
      '[Realtime] downgraded before first real upload (cache was optimistic, actual check disagreed): $reason',
    );
    await ref.read(liveAsrControllerProvider.notifier).stop();
    state = state.copyWith(realtimeTranscribe: false, realtimeDowngradeReason: reason);
    return false;
  }

  Future<RealtimeToggleResult> setRealtimeTranscribe(bool value) async {
    if (state.phase != RecordingPhase.idle) {
      return RealtimeToggleResult.lockedWhileRecording;
    }

    // 録音自体は常に可能なので、ここでブロックするのはRealtimeのON操作のみ。
    if (value) {
      final reason = await _resolveRealtimeEligibility();
      switch (reason) {
        case RealtimeDowngradeReason.requiresUpgrade:
          return RealtimeToggleResult.requiresUpgrade;
        case RealtimeDowngradeReason.insufficientCredits:
          return RealtimeToggleResult.insufficientCredits;
        case RealtimeDowngradeReason.unresolved:
          return RealtimeToggleResult.unresolved;
        case null:
          break;
      }
    }

    state = state.copyWith(
      realtimeTranscribe: value,
      clearErrorMessage: true,
      clearRealtimeDowngradeReason: true,
    );
    // Preferences に保存
    await RecordingPreferences().setRealtimeTranscribe(value);
    return RealtimeToggleResult.ok;
  }

  Future<void> addReaction(String momentType) async {
    final lectureId = state.currentLectureId;
    if (lectureId == null) return;
    await _momentRepo.addMoment(
      lectureId: lectureId,
      momentType: momentType,
      timestampSec: state.elapsedSeconds,
    );
    ref.read(outboxSyncServiceProvider).pushAll();
  }

  Future<void> addNote(String text) async {
    final lectureId = state.currentLectureId;
    if (lectureId == null) return;
    await _momentRepo.addMoment(
      lectureId: lectureId,
      momentType: 'note',
      noteText: text,
      timestampSec: state.elapsedSeconds,
    );
    ref.read(outboxSyncServiceProvider).pushAll();
  }

  Future<void> deleteMoment(String id) async {
    await _momentRepo.deleteMoment(id);
    ref.read(outboxSyncServiceProvider).pushAll();
  }

  Future<void> setTitle(String newTitle) async {
    state = state.copyWith(title: newTitle);
    final lecture = state.lecture;
    if (lecture != null) {
      await _repo.updateLectureTitle(
        userId: lecture.userId,
        lectureId: lecture.id,
        title: newTitle,
      );
    }
  }

  Future<void> setCourseId(String? courseId) async {
    state = state.copyWith(
      courseId: courseId,
      forceClearCourseId: courseId == null,
    );
    final lecture = state.lecture;
    if (lecture != null) {
      await _repo.updateLectureCourse(
        userId: lecture.userId,
        lectureId: lecture.id,
        courseId: courseId,
      );
    }
  }

  Future<void> upload() async {
    if (!state.canUpload) return;

    final lecture = state.lecture;
    if (lecture == null) return;

    state = state.copyWith(phase: RecordingPhase.uploading, clearErrorMessage: true);
    // ここから先はもう「録音中」ではない(結果の成否によらず)。Recording
    // Recoveryの誤検出防止フラグを早めに下ろしておく。
    ref.read(recordingRecoveryServiceProvider).setActiveRecordingLectureId(null);

    // ★ ここから「アップロードジョブを登録し終える」までは、OSに止められては
    // いけない区間。stop()でオーディオセッションが終わると
    // UIBackgroundModes:audio の保護が切れるため、直後のFFmpegエンコード中に
    // 画面ロック・アプリ切替が起きるとiOSは数秒でアプリをサスペンドする。
    // そうなるとenqueueMasterAudioUploadに到達せず、録音は端末に残ったまま
    // サーバーへ一切送られない(テスターの講義3件がこれで丸1日取り残された)。
    // iOSへ明示的に実行猶予(概ね30秒)を要求して、この区間を守る。
    final bgTaskId = await BackgroundTask.begin('lefture.finalizeRecording');
    final elapsed = Stopwatch()..start();
    var stage = 'trace_start';

    try {
      if (lecture.isRealtime == true) {
        final recent = DevLog.diagnosticLines;
        await UploadTrace.begin(
          lecture.id,
          preamble: recent.length <= 150 ? recent : recent.sublist(recent.length - 150),
        );
      }
      stage = 'stop_audio_stream';
      DevLog.add('[SaveRecording] lecture=${lecture.id} stage=$stage realtime=${lecture.isRealtime} chunks=$_currentChunkIndex');
      await _audioStreamSub?.cancel();
      // Androidのforeground serviceはここでは畳まない。あちらでアプリを
      // 生かしているのはマイクではなくサービスなので、エンコードが終わるまで
      // 残す必要がある(下のfinallyで畳む)。
      stage = 'stop_recorder';
      DevLog.add('[SaveRecording] lecture=${lecture.id} stage=$stage elapsedMs=${elapsed.elapsedMilliseconds}');
      await _recorder.stop(releaseBackgroundService: false);
      stage = 'stop_asr';
      DevLog.add('[SaveRecording] lecture=${lecture.id} stage=$stage elapsedMs=${elapsed.elapsedMilliseconds}');
      await ref.read(liveAsrControllerProvider.notifier).stop();
      _timer?.cancel();

      // 1. マスター音声は録音中ずっと継続エンコードされてきている(named pipe +
      // fragmented MP4)。ここでは最後のフラグメントを確定させてファイルを
      // 閉じ、続けてシーク可能な普通のMP4へ無劣化remux(-c copy)するので、
      // 通常はどちらもほぼ一瞬で終わる。実機での所要時間を測っておく
      // (--dart-define=IS_TEST_MODE=true のビルドならDevLogオーバーレイで
      // 確認できる)。iOSの実行猶予は概ね30秒なので、ここが何秒かかっているかが
      // 再発リスクの直接の指標になる。
      stage = 'finalize_master';
      DevLog.add('[SaveRecording] lecture=${lecture.id} stage=$stage elapsedMs=${elapsed.elapsedMilliseconds}');
      final encodeStartedAt = DateTime.now();
      final masterM4aPath = await _recorder.finalizeContinuousMasterEncode(lecture.id);
      final encodeMs = DateTime.now().difference(encodeStartedAt).inMilliseconds;
      final encodedBytes = await File(masterM4aPath).length();
      final remaining = await BackgroundTask.remainingSeconds();
      DevLog.add(
        '⏱️ [Upload] Master audio finalized in ${(encodeMs / 1000).toStringAsFixed(1)}s '
        '(${(encodedBytes / (1024 * 1024)).toStringAsFixed(1)}MB m4a). '
        'Background time left: ${BackgroundTask.formatRemaining(remaining)}',
      );

      // 2. 最後のチャンクをフラッシュ（Realtime Transcribe が On の場合のみ）。
      // ここではまだDBに書き込まない — expectedChunksが確定してから
      // ジョブを登録する必要があるため(下記3を参照)。
      String? finalChunkPath;
      double? finalChunkStartTime;
      double? finalChunkEndTime;
      stage = 'final_chunk';
      DevLog.add('[SaveRecording] lecture=${lecture.id} stage=$stage elapsedMs=${elapsed.elapsedMilliseconds}');
      // ★ onChunkReady/_pauseRecordingと同じゲートを通す。録音開始直後に
      // 保存された場合、まだ1件もチャンクが来ておらず、ここが「実際に
      // アップロードするかどうか」を初めて確定させる機会になりうる。
      if (await _confirmRealtimeBeforeFirstUpload()) {
        final finalFlushed = _chunker?.flush();
        if (finalFlushed != null && finalFlushed.data.isNotEmpty) {
          DevLog.add('[Chunker] Final chunk is ready! Size: ${finalFlushed.data.length} bytes (Start: ${finalFlushed.startTimeSec}s)');
          finalChunkPath = await _recorder.savePcmAsM4a(finalFlushed.data, lecture.id);
          finalChunkStartTime = finalFlushed.startTimeSec;
          finalChunkEndTime = finalFlushed.startTimeSec + finalFlushed.data.length / kMasterPcmBytesPerSecond;
        }
      } else {
        DevLog.add('[Upload] Realtime Transcribe is OFF, skipping final chunk upload');
        _chunker?.flush(); // メモリ解放のためflushは呼ぶが結果は使わない
      }
      final totalChunks = finalChunkPath != null ? _currentChunkIndex + 1 : _currentChunkIndex;
      final nextChunkSequenceIndex = _currentChunkIndex;

      // 3〜6. expectedChunks確定→最終チャンク登録→マスター登録→自動分析予約、
      // の順序が重要な一連の処理はfinalizeRecordingUploadに切り出してある
      // (Recording Recoveryの確定フローとも共有するため)。
      // ★ expectedChunksを最終チャンクのジョブ登録より先に確定させる理由:
      // 以前はこれを最後(ジョブ登録の後)に書いていたため、最終チャンクの
      // ジョブ挿入(→UploadManagerがDB監視で即座に処理を開始)がexpectedChunksの
      // コミットより先に完了してしまうことがあった。その場合UploadManagerは
      // expectedChunks==nullのまま自動分析発火の判定をスキップし、以降二度と
      // 再判定されない(=自動分析が永久に発火しない)バグがあった。
      //
      // ★ 自動分析の予約が必要な理由: 最後のチャンクは「一時停止した瞬間」
      // (toggleStartStopResumeのpause分岐)にエンキューされ、多くの場合その
      // まま数秒で送信完了してしまう。ところがexpectedChunksが書かれるのは
      // ユーザーが保存を押したこの時点なので、UploadManager側の「最後の
      // チャンク完了時に発火」判定はexpectedChunks==nullのまま素通りし、
      // 以降その講義では二度とaudio_uploadジョブが完了しないため再判定される
      // 機会が無かった(保存画面で数分悩んでから保存した場合は必ずこれに該当する)。
      stage = 'enqueue_uploads';
      DevLog.add('[SaveRecording] lecture=${lecture.id} stage=$stage elapsedMs=${elapsed.elapsedMilliseconds}');
      await finalizeRecordingUpload(
        repo: _repo,
        uploadManager: _uploadMgr,
        lecture: lecture,
        masterM4aPath: masterM4aPath,
        totalChunks: totalChunks,
        finalChunkPath: finalChunkPath,
        finalChunkStartTime: finalChunkStartTime,
        finalChunkEndTime: finalChunkEndTime,
        nextChunkSequenceIndex: nextChunkSequenceIndex,
      );
      if (finalChunkPath != null) _currentChunkIndex++;

      _enterQueuedPhase();

    } catch (e, st) {
      DevLog.add('[SaveRecording] failed lecture=${lecture.id} stage=$stage elapsedMs=${elapsed.elapsedMilliseconds} error=$e\n$st');
      reportRawError(e, origin: 'recording_controller.upload', stack: st);
      unawaited(UploadTrace.finish(lecture.id, outcome: 'save_failed'));
      state = state.copyWith(
        phase: RecordingPhase.error,
        errorMessage: 'Save failed: $e'
      );
    } finally {
      // 守るべき区間はここで終わり。Androidの常駐通知を畳み、iOSの実行猶予を
      // 返上する。返上を忘れるとiOSはアプリを強制終了するため、必ずfinallyで。
      await _recorder.releaseBackgroundService();
      await BackgroundTask.end(bgTaskId);
    }
  }

  Future<void> cancelAndDiscard() async {
    ref.read(recordingRecoveryServiceProvider).setActiveRecordingLectureId(null);
    await _audioStreamSub?.cancel();
    await _recorder.stop();
    await ref.read(liveAsrControllerProvider.notifier).stop();
    _timer?.cancel();
    _dbSubscription?.cancel();

    if (state.currentLectureId != null) {
      final lectureId = state.currentLectureId!;
      await _recorder.abortContinuousMasterEncode(lectureId);
      await _recorder.cleanUpMasterAudioFiles(lectureId);

      // 1. Supabase側の未完了ジョブをキャンセル
      try {
        await ref.read(jobRepositoryProvider).cancelJobsForLecture(lectureId: lectureId);
      } catch (e) {
        DevLog.add('⚠️ [CancelAndDiscard] ジョブキャンセルのエラー(無視可能): $e');
      }

      // 2. ローカルのジョブ/アセットを消してこれ以上チャンクが送られないようにする
      await _repo.deleteLectureJobsAndAssets(lectureId);

      // 3. 講義本体をローカルDBおよびSupabaseから完全物理削除(Hard Delete)
      await ref.read(lectureRepositoryProvider).hardDeleteLecture(lectureId: lectureId);
    }

    // `RecordingState.idle()`はrealtimeTranscribe/autoStartAnalysisを常に
    // デフォルト値(false/true)にリセットしてしまう。build()時と同様、保存済み
    // のユーザー設定を読み直さないと、Discardする度にRealtime Transcribeの
    // トグルが勝手にOffへ戻ってしまう。
    final prefs = RecordingPreferences();
    state = RecordingState.idle().copyWith(
      realtimeTranscribe: prefs.getRealtimeTranscribe(),
      autoStartAnalysis: prefs.getAutoStartAnalysis(),
    );
  }

  Future<void> uploadAudioFile(String pickedFilePath) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      state = state.copyWith(
        phase: RecordingPhase.error,
        errorMessage: 'You must be signed in to upload.',
      );
      return;
    }

    if (state.courseId == null) {
      state = state.copyWith(
        phase: RecordingPhase.error,
        errorMessage: 'Please select a course before uploading.',
      );
      return;
    }

    state = state.copyWith(phase: RecordingPhase.uploading, clearErrorMessage: true);

    // 録音の保存([upload])と同じ理由でOSに止められては困る区間。大きめの
    // 音声ファイルのコピーが挟まるうえ、途中で止まると講義行だけが作られて
    // アップロードジョブが登録されない状態になりうる。
    final bgTaskId = await BackgroundTask.begin('lefture.importAudioFile');

    try {
      // ★ file_pickerが返すpathは、Androidでは(content://のような直接開けない
      // URIを扱えるファイルパスに変換するため)アプリのキャッシュディレクトリ
      // (.../cache/file_picker/...)を指している。キャッシュはOSが低ストレージ
      // 時などに予告無く消去できる領域で、実際にアップロードのリトライが何日も
      // 詰まっている間に消えて「二度と成功しないアップロード」になった事故が
      // あった。録音した音声(audio_recorder_service.dart)は最初から
      // getApplicationDocumentsDirectory(永続領域)に保存しているのに、
      // ファイル選択インポートだけこの一時領域に依存していたのが原因。
      // アップロードジョブに載せる前に、ここで確実に永続領域へコピーする。
      DevLog.add('[UploadAudioFile] 0/4 copying picked file to persistent storage...');
      final localFilePath = await _copyPickedFileToPersistentStorage(pickedFilePath);
      DevLog.add('[UploadAudioFile] 0/4 copied to $localFilePath');

      DevLog.add('[UploadAudioFile] 1/4 creating draft lecture...');
      final lectureId = await _repo.createDraftLecture(
        userId: user.id,
        presetCourseId: state.courseId,
        presetTitle: state.title.isNotEmpty ? state.title : null,
        autoStartAnalysis: state.autoStartAnalysis,
        isRealtime: false, // 外部ファイルは常にプレレコ
        recordingLanguage: _dbRecordingLanguage(ref.read(recordingLanguageControllerProvider)),
        displayLanguage: ref.read(displayLanguageControllerProvider),
      );
      DevLog.add('[UploadAudioFile] 2/4 draft lecture created: $lectureId');

      // コースが選択されていればWhisperコンテキストをフェッチして保存
      final courseId = state.courseId;
      if (courseId != null) {
        final context = await _buildWhisperContext(uid: user.id, courseId: courseId);
        if (context.isNotEmpty) {
          await _repo.saveWhisperContext(lectureId: lectureId, whisperContext: context);
        }
      }

      DevLog.add('[UploadAudioFile] 3/4 enqueueing master audio upload...');
      await _repo.enqueueMasterAudioUpload(
        userId: user.id,
        lectureId: lectureId,
        localPath: localFilePath,
      );

      DevLog.add('[UploadAudioFile] 4/4 finishing lecture recording...');
      await _repo.finishLectureRecording(
        lectureId: lectureId,
        expectedChunks: 0, // プレレコなので expectedChunks=0
      );

      _enterQueuedPhase();
      _uploadMgr.tryProcessQueue();

    } catch (e) {
      state = state.copyWith(
        phase: RecordingPhase.error,
        errorMessage: 'Upload failed: $e'
      );
    } finally {
      await BackgroundTask.end(bgTaskId);
    }
  }

  /// queuedはマイクボタンの「完了」アニメーション表示専用の一時状態。
  /// 以前はこの後idleへ戻す処理をRecordingPage側のFuture.delayed+pop
  /// に任せていたため、アニメーション中に画面を閉じられるとcontext.mounted
  /// がfalseになりidleへ戻れず、録音ボタンが永久に無効化されたままになる
  /// バグがあった。ページの生死に関係なくController自身が責任を持って戻す。
  void _enterQueuedPhase() {
    state = state.copyWith(phase: RecordingPhase.queued);
    Future.delayed(const Duration(milliseconds: 900), () {
      if (ref.mounted && state.phase == RecordingPhase.queued) {
        ref.invalidateSelf();
      }
    });
  }

  /// file_pickerが返したpath(Androidではアプリのキャッシュ領域を指す)を、
  /// OSに予告無く消去されない永続領域(getApplicationDocumentsDirectory)へ
  /// コピーし、コピー後のpathを返す。ファイル名の衝突を避けるため
  /// タイムスタンプ+元のファイル名でリネームする。
  Future<String> _copyPickedFileToPersistentStorage(String pickedFilePath) async {
    final source = File(pickedFilePath);
    if (!await source.exists()) {
      throw Exception('Picked file not found at $pickedFilePath');
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final importsDir = Directory(p.join(docsDir.path, 'imported_audio'));
    await importsDir.create(recursive: true);

    final destPath = p.join(
      importsDir.path,
      '${DateTime.now().millisecondsSinceEpoch}_${p.basename(pickedFilePath)}',
    );
    final copied = await source.copy(destPath);
    return copied.path;
  }

  Future<void> openSettingsIfNeeded() async {
    await openAppSettings();
  }

  void clearTransientNotice() {
    if (state.transientNotice == null) return;
    state = state.copyWith(clearTransientNotice: true);
  }

  /// 録音言語を変更する。録音中(Recording中)に呼ばれた場合は、
  /// ローカルDB/Supabaseの講義メタデータを更新し、Live ASRエンジンの
  /// 再起動を行ってシームレスに新言語へ切り替える。
  Future<void> updateRecordingLanguage(String newLanguageCode) async {
    await ref.read(recordingLanguageControllerProvider.notifier).setLanguage(newLanguageCode);

    final lectureId = state.currentLectureId;
    if (lectureId != null) {
      // 1. ローカルDBとSupabaseの講義メタデータを新言語に更新
      final dbLanguage = _dbRecordingLanguage(newLanguageCode);
      await _repo.updateLectureRecordingLanguage(lectureId, dbLanguage);
      try {
        await supabase.from('lectures').update({
          'recording_language': dbLanguage,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', lectureId);
      } catch (e) {
        DevLog.add('⚠️ [RecordingController] Failed to sync updated recording_language to Supabase: $e');
      }
    }

    // 2. 録音中かつリアルタイム文字起こしが有効なら、Live ASRエンジンを安全に引き継ぎ再起動
    if ((state.phase == RecordingPhase.recording || state.phase == RecordingPhase.paused) &&
        state.realtimeTranscribe) {
      final liveAsrNotifier = ref.read(liveAsrControllerProvider.notifier);
      final currentSec = liveAsrNotifier.currentAudioSec;
      await liveAsrNotifier.stop();
      if (state.phase == RecordingPhase.recording) {
        await liveAsrNotifier.start(
          newLanguageCode,
          initialOffsetSec: currentSec > 0 ? currentSec : state.elapsedSeconds.toDouble(),
          // 言語を変えただけで、録音セッション自体は続いている。
          // 切り替え前までのオンデバイス字幕を消してはいけない。
          preserveHistory: true,
        );
      }
    }
  }
}
