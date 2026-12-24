import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_downloader/core/providers.dart';
import 'package:youtube_downloader/data/native_storage.dart';
import 'package:youtube_downloader/data/ytdlp_service.dart';
import 'package:youtube_downloader/domain/download_task.dart';
import 'package:youtube_downloader/domain/media_info.dart';
import 'package:youtube_downloader/features/downloads/download_config.dart';
import 'package:youtube_downloader/features/downloads/downloads_controller.dart';

/// A yt-dlp stand-in: no Android needed.
class FakeYtDlp extends YtDlpService {
  FakeYtDlp(this.behavior);

  final Future<DownloadedFile> Function(String taskId, int call) behavior;
  final List<String> startedUrls = [];
  int calls = 0;
  int running = 0;
  int maxRunning = 0;

  @override
  Future<DownloadedFile> download({
    required String taskId,
    required String url,
    required String formatSelector,
    required bool audioOnly,
  }) async {
    startedUrls.add(url);
    running++;
    if (running > maxRunning) maxRunning = running;
    try {
      return await behavior(taskId, ++calls);
    } finally {
      running--;
    }
  }

  @override
  Future<void> cancel(String taskId) async {}

  @override
  Future<void> keepAlive(String text) async {}

  @override
  Future<void> keepAliveStop() async {}

  @override
  Future<void> discard(String taskId) async {}

  @override
  Future<void> pruneTemp(Set<String> keepIds) async {}
}

class FakeStorage extends NativeStorage {
  const FakeStorage();

  @override
  Future<String> saveToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
  }) async =>
      'content://fake/$fileName';
}

Future<DownloadedFile> _ok(String taskId, int call) async {
  await Future<void>.delayed(const Duration(milliseconds: 15));
  return const DownloadedFile(path: '/tmp/video', extension: 'mp4');
}

Future<ProviderContainer> _container(
  FakeYtDlp fake, {
  Map<String, Object> savedPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(savedPrefs);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      ytDlpServiceProvider.overrideWithValue(fake),
      nativeStorageProvider.overrideWithValue(const FakeStorage()),
      downloadConfigProvider.overrideWithValue(
        const DownloadConfig(
          maxRetries: 2,
          retryDelays: [Duration(milliseconds: 5)],
          stallTimeout: Duration(seconds: 30),
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

MediaInfo _media(int i) => MediaInfo(
      url: 'https://example.com/video$i',
      title: 'Video $i',
      author: 'Author',
      platform: 'Web',
      options: const [],
    );

const _option = QualityOption(label: 'Best', formatSelector: 'b');

Future<void> _waitFor(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('Timed out waiting for the queue');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

bool _all(ProviderContainer c, DownloadStatus status) => c
    .read(downloadsControllerProvider)
    .every((t) => t.status == status);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('5 downloads run one at a time, in the order they were added', () async {
    final fake = FakeYtDlp(_ok);
    final container = await _container(fake);
    final controller = container.read(downloadsControllerProvider.notifier);

    for (var i = 1; i <= 5; i++) {
      expect(controller.start(_media(i), _option), isTrue);
    }
    await _waitFor(() => _all(container, DownloadStatus.completed));

    expect(fake.maxRunning, 1, reason: 'never two downloads at once');
    expect(fake.startedUrls, [for (var i = 1; i <= 5; i++) 'https://example.com/video$i']);
  });

  test('the same link and quality cannot be queued twice', () async {
    final fake = FakeYtDlp(_ok);
    final container = await _container(fake);
    final controller = container.read(downloadsControllerProvider.notifier);

    expect(controller.start(_media(1), _option), isTrue);
    expect(controller.start(_media(1), _option), isFalse);
    await _waitFor(() => _all(container, DownloadStatus.completed));
    expect(container.read(downloadsControllerProvider), hasLength(1));
    expect(fake.calls, 1);
  });

  test('an interrupted download is recovered after a restart', () async {
    final interrupted = DownloadTask(
      id: '1',
      url: 'https://example.com/video1',
      title: 'Video 1',
      author: 'Author',
      platform: 'Web',
      optionLabel: 'Best',
      formatSelector: 'b',
      audioOnly: false,
      createdAt: DateTime(2026),
      status: DownloadStatus.downloading,
      progress: 0.4,
    );
    final fake = FakeYtDlp(_ok);
    final container = await _container(
      fake,
      savedPrefs: {'downloads_history': jsonEncode([interrupted.toJson()])},
    );

    // Reading the provider is what "launching the app" does.
    expect(
      container.read(downloadsControllerProvider).single.status,
      DownloadStatus.recovering,
    );
    await _waitFor(() => _all(container, DownloadStatus.completed));
    expect(fake.calls, 1);
  });

  test('network errors are retried, then the task fails (never "completed")', () async {
    final fake = FakeYtDlp(
      (id, call) async => throw PlatformException(
        code: 'ytdlp_error',
        message: 'Unable to download webpage: connection reset',
      ),
    );
    final container = await _container(fake);
    container.read(downloadsControllerProvider.notifier).start(_media(1), _option);

    await _waitFor(() => _all(container, DownloadStatus.failed));
    expect(fake.calls, 3, reason: '1 try + 2 automatic retries');
    expect(container.read(downloadsControllerProvider).single.error, isNotNull);
  });

  test('an invalid link is not retried', () async {
    final fake = FakeYtDlp(
      (id, call) async => throw PlatformException(
        code: 'ytdlp_error',
        message: 'Unsupported URL: https://example.com/video1',
      ),
    );
    final container = await _container(fake);
    container.read(downloadsControllerProvider.notifier).start(_media(1), _option);

    await _waitFor(() => _all(container, DownloadStatus.failed));
    expect(fake.calls, 1);
  });

  test('a failed download keeps the queue moving', () async {
    final fake = FakeYtDlp((id, call) async {
      if (call == 1) {
        throw PlatformException(code: 'ytdlp_error', message: 'Unsupported URL');
      }
      return _ok(id, call);
    });
    final container = await _container(fake);
    final controller = container.read(downloadsControllerProvider.notifier);
    controller.start(_media(1), _option);
    controller.start(_media(2), _option);

    await _waitFor(
      () => container.read(downloadsControllerProvider).every((t) => !t.isActive),
    );
    final statuses = container.read(downloadsControllerProvider).map((t) => t.status);
    expect(statuses, containsAll([DownloadStatus.failed, DownloadStatus.completed]));
  });
}
