import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/application/recording/upload_manager.dart';
import 'package:lefture/application/recording/upload_trace.dart';
import 'package:lefture/core/utils/dev_log.dart';
import 'package:lefture/infrastructure/local_db/app_database.dart';
import 'package:lefture/infrastructure/local_db/repositories/recording_repository_drift.dart';
import 'package:lefture/infrastructure/supabase/services/lecture_write_service.dart';

class EmptyTransferStorage extends Fake implements PersistentStorage {
  @override
  Future<void> initialize() async {}

  @override
  Future<List<TaskRecord>> retrieveAllTaskRecords() async => [];

  @override
  Future<List<Task>> retrieveAllPausedTasks() async => [];

  @override
  Future<List<ResumeData>> retrieveAllResumeData() async => [];
}

class EmptyJobs extends Fake implements RecordingRepositoryDrift {
  @override
  Stream<List<LocalUploadJob>> watchPendingJobs() => const Stream.empty();

  @override
  Future<LocalUploadJob?> getJobById(String jobId) async => null;
}

class UnusedLectureWriter extends Fake implements LectureWriteService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('records sampled PUT bytes and the HTTP result by task ID', () async {
    final downloader = FileDownloader(
      persistentStorage: EmptyTransferStorage(),
    );
    const connectivity = MethodChannel(
      'dev.fluttercommunity.plus/connectivity_status',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(connectivity, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(connectivity, null));
    final logs = <String>[];
    DevLog.tap = logs.add;
    addTearDown(() => DevLog.tap = null);

    final manager = UploadManager(
      repo: EmptyJobs(),
      lectureWriter: UnusedLectureWriter(),
    );
    manager.initialize();
    addTearDown(() {
      manager.dispose();
      UploadTrace.inspect = null;
    });

    await downloader.ready;
    const group = 'lefture_master_audio_upload';
    final task = UploadTask(
      taskId: 'test-upload',
      url: 'https://example.invalid/signed?token=test',
      filename: 'master.m4a',
      group: group,
      updates: Updates.statusAndProgress,
    );
    final callbacks = downloader.downloaderForTesting;
    final progress = callbacks.groupProgressCallbacks[group]!;
    final status = callbacks.groupStatusCallbacks[group]!;

    progress(TaskProgressUpdate(task, 0));
    progress(TaskProgressUpdate(task, 0.02, 5000));
    progress(TaskProgressUpdate(task, 0.07, 5000));
    progress(TaskProgressUpdate(task, 0.42, 5000));
    progress(TaskProgressUpdate(task, 0.92, 5000));
    progress(TaskProgressUpdate(task, 0.999, 5000));
    progress(TaskProgressUpdate(task, 1));
    status(TaskStatusUpdate(task, TaskStatus.complete, null, null, null, 200));
    progress(TaskProgressUpdate(task, 0.999));
    await Future<void>.delayed(Duration.zero);

    final putLogs = logs.where((line) => line.contains('Master audio PUT'));
    expect(putLogs, [
      contains(
        'job=test-upload percent=2.0 estimatedSentBytes=100 totalBytes=5000',
      ),
      contains(
        'job=test-upload percent=42.0 estimatedSentBytes=2100 totalBytes=5000',
      ),
      contains(
        'job=test-upload percent=92.0 estimatedSentBytes=4600 totalBytes=5000',
      ),
      contains(
        'job=test-upload percent=99.9 estimatedSentBytes=4995 totalBytes=5000',
      ),
      contains('job=test-upload status=complete http=200'),
      contains(
        'job=test-upload percent=99.9 estimatedSentBytes=null totalBytes=null',
      ),
    ]);
    expect(logs.join(), isNot(contains('token=test')));
  });
}
