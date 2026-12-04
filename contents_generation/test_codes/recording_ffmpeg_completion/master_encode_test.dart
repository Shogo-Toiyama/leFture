import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lefture/core/services/audio_record/audio_recorder_service.dart';
import 'package:lefture/core/utils/dev_log.dart';

class TestRecorder extends AudioRecorderService {
  TestRecorder(this.directory, this.outputDuration);

  final Directory directory;
  final Duration outputDuration;
  int probes = 0;

  @override
  Future<String> getMasterPipePath(String lectureId) async =>
      '${directory.path}/master.pipe';

  @override
  Future<String> getMasterM4aPath(String lectureId) async =>
      '${directory.path}/master.m4a';

  @override
  Future<String> getMasterRawPath(String lectureId) async =>
      '${directory.path}/master.raw';

  @override
  Future<Duration?> probeAudioDuration(String path) async {
    expect(await File(path).readAsString(), 'seekable audio');
    probes++;
    return outputDuration;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const record = MethodChannel('com.llfbandit.record/messages');
  const ffmpeg = MethodChannel('flutter.arthenica.com/ffmpeg_kit');
  const events = MethodChannel('flutter.arthenica.com/ffmpeg_kit_event');

  for (final scenario in [
    'short',
    'evicted',
    'truncated',
    'raw_retry',
    'late_exit',
  ]) {
    test('master completion with $scenario', () async {
      final diagnostics = <String>[];
      DevLog.tap = diagnostics.add;
      addTearDown(() => DevLog.tap = null);
      final directory = await Directory.systemTemp.createTemp('lefture_master');
      addTearDown(() => directory.delete(recursive: true));
      messenger.setMockMethodCallHandler(record, (_) async => null);
      messenger.setMockMethodCallHandler(events, (_) async => null);
      final recorder = TestRecorder(
        directory,
        scenario == 'truncated' || scenario == 'raw_retry'
            ? const Duration(milliseconds: 500)
            : const Duration(seconds: 1),
      );
      addTearDown(recorder.dispose);
      final pcm = Uint8List(32000);
      if (scenario == 'raw_retry') {
        await File(await recorder.getMasterRawPath('test')).writeAsBytes(pcm);
      }
      final commands = <List<String>>[];
      final executions = <int>[];
      final sessionLookups = <int>[];
      final nativeExit = Completer<void>();
      final cancellations = <int>[];
      Map<String, Object> session(int id) => {
        'sessionId': id,
        'type': 1,
        'createTime': 0,
        'command': commands[id - 1].join(' '),
        'arguments': commands[id - 1],
      };

      messenger.setMockMethodCallHandler(ffmpeg, (call) async {
        switch (call.method) {
          case 'getLogLevel':
            return 32;
          case 'getPlatform':
          case 'getArch':
          case 'getPackageName':
            return 'test';
          case 'isLTSBuild':
            return false;
          case 'enableRedirection':
          case 'setLogLevel':
            return null;
          case 'ffmpegSession':
            commands.add(
              List<String>.from(call.arguments['arguments'] as List),
            );
            return session(commands.length);
          case 'ffmpegSessionExecute':
            final id = call.arguments['sessionId'] as int;
            final command = commands[id - 1];
            final output = File(command.last);
            executions.add(id);
            if (id == 1) {
              final pipe = File(command[command.indexOf('-i') + 1]);
              final bytes = await pipe.openRead().fold<int>(
                0,
                (total, data) => total + data.length,
              );
              expect(bytes, pcm.length);
              await output.writeAsString('fragmented audio');
              if (scenario == 'late_exit') await nativeExit.future;
            } else {
              await output.writeAsString(
                command.contains('+faststart') && command.contains('copy')
                    ? 'seekable audio'
                    : 're-encoded audio',
              );
            }
            return null;
          case 'abstractSessionGetReturnCode':
            final id = call.arguments['sessionId'] as int;
            sessionLookups.add(id);
            if (id == 1 && scenario != 'short' && scenario != 'late_exit') {
              throw PlatformException(code: 'SESSION_NOT_FOUND');
            }
            return 0;
          case 'cancelSession':
            cancellations.add(call.arguments['sessionId'] as int);
            nativeExit.complete();
            return null;
          default:
            throw MissingPluginException(call.method);
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(ffmpeg, null));

      await recorder.startContinuousMasterEncode('test');
      await recorder.writeContinuousMasterData(pcm, 'test');
      final output = File(await recorder.getMasterM4aPath('test'));
      if (scenario == 'truncated') {
        await expectLater(
          recorder.finalizeContinuousMasterEncode('test'),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains('master duration mismatch'),
            ),
          ),
        );
        expect(await output.readAsString(), 'fragmented audio');
      } else {
        expect(
          await recorder.finalizeContinuousMasterEncode(
            'test',
            watchdogTimeout: scenario == 'late_exit'
                ? const Duration(milliseconds: 100)
                : const Duration(seconds: 20),
          ),
          output.path,
        );
        expect(
          await output.readAsString(),
          scenario == 'raw_retry' ? 're-encoded audio' : 'seekable audio',
        );
      }
      expect(sessionLookups, scenario == 'raw_retry' ? [1, 2, 3] : [1, 2]);
      expect(recorder.probes, scenario == 'short' ? 0 : 1);
      expect(executions, scenario == 'raw_retry' ? [1, 2, 3] : [1, 2]);
      expect(cancellations, scenario == 'late_exit' ? [1] : isEmpty);
      final checkpoints = [
        'remux started',
        'remux execution ended',
        'remux result',
        if (scenario != 'short') ...['ffprobe started', 'ffprobe ended'],
      ];
      expect(
        diagnostics.expand((line) => checkpoints.where(line.contains)).toList(),
        checkpoints,
      );
    });
  }
}
