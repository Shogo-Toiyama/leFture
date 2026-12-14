# Recording finalization on December 3, 2026

The change uses the FFmpegKit method response to observe native execution completion. It checks the remuxed audio against the submitted PCM duration when the exit status is unavailable or arrives after the timeout.

The Flutter suite passed 11 tests in about 3 seconds. The new regression cases exercise the real recorder service with a named pipe, synthetic PCM and a mocked FFmpegKit channel. They cover a normal exit, an evicted session, truncated output, automatic re-encoding from complete PCM, and an exit that arrives after the timeout. The upload trace test verifies that a failed save remains on disk across a restart when the reporter cannot queue it.

The command ran from `user_interface`.

```shell
flutter test --no-pub ../contents_generation/test_codes/recording_ffmpeg_completion/master_encode_test.dart test/application/recording/upload_trace_test.dart test/fixture_audio_recorder_service_test.dart test/presentation/pages/recording/recording_page_test.dart
```

The test used no production data or token-based APIs and incurred no API cost. Physical Android and iOS recordings, native AAC output and the upload to R2 remain unverified by this suite.
