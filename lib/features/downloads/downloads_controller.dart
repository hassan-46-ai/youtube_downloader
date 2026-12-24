import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_downloader/core/providers.dart';
import 'package:youtube_downloader/core/utils/app_log.dart';
import 'package:youtube_downloader/core/utils/error_kind.dart';
import 'package:youtube_downloader/core/utils/error_messages.dart';
import 'package:youtube_downloader/core/utils/formatters.dart';
import 'package:youtube_downloader/core/utils/mime.dart';
import 'package:youtube_downloader/data/native_storage.dart';
import 'package:youtube_downloader/data/ytdlp_service.dart';
import 'package:youtube_downloader/domain/download_task.dart';
import 'package:youtube_downloader/domain/media_info.dart';
import 'package:youtube_downloader/features/downloads/download_config.dart';

/// Why the running download was stopped on purpose.
enum _Interrupt { pause, cancel, stall }

/// The download queue.
///
/// * Exactly ONE worker loop exists (`_workerRunning`), and it processes ONE
///   task at a time, oldest first. Adding downloads never starts a second one.
/// * Every state change is saved, so the queue survives a crash. On launch,
///   unfinished tasks become `recovering` and the worker resumes them.
/// * Resuming relies on yt-dlp: it keeps `<id>.*.part` files and continues with
///   HTTP Range requests (or its fragment list). If the server refuses, yt-dlp
///   restarts that file by itself. The partial files are kept on failures that
///   can be retried and deleted when the task is canceled or its link is invalid.
class DownloadsController extends Notifier<List<DownloadTask>> {
  static const _tag = 'Downloads';

  final Map<String, _Interrupt> _interrupts = {};
  bool _workerRunning = false;
  String? _currentId;
  int _sequence = 0;

  YtDlpService get _service => ref.read(ytDlpServiceProvider);
  NativeStorage get _storage => ref.read(nativeStorageProvider);
  DownloadConfig get _config => ref.read(downloadConfigProvider);

  @override
  List<DownloadTask> build() {
    final restored =
        ref.read(downloadsStoreProvider).load().map(_recover).toList();
    Future.microtask(() {
      unawaited(_service.pruneTemp(state.map((t) => t.id).toSet()));
      _kick();
    });
    return restored;
  }

  // ------------------------------------------------------------ public API

  /// Adds a download to the queue. Returns false if it is already queued.
  bool start(MediaInfo media, QualityOption option) {
    final duplicate = state.any(
      (t) =>
          t.isActive &&
          t.url == media.url &&
          t.formatSelector == option.formatSelector,
    );
    if (duplicate) {
      AppLog.info(_tag, 'Ignored a duplicate request');
      return false;
    }

    final now = DateTime.now();
    final task = DownloadTask(
      id: '${now.microsecondsSinceEpoch}${_sequence++}',
      url: media.url,
      title: media.title,
      author: media.author,
      platform: media.platform,
      thumbnailUrl: media.thumbnailUrl,
      optionLabel: option.label,
      formatSelector: option.formatSelector,
      audioOnly: option.audioOnly,
      createdAt: now,
    );
    state = [task, ...state]; // newest first in the list; the worker takes the oldest
    _persist();
    _kick();
    return true;
  }

  void pause(String id) {
    final task = _find(id);
    if (task == null) return;

    if (id == _currentId && task.status == DownloadStatus.downloading) {
      _interrupts[id] = _Interrupt.pause;
      unawaited(_service.cancel(id)); // keeps the partial files
    } else if (task.isRunnable) {
      _setStatus(id, DownloadStatus.paused);
    }
  }

  void resume(String id) {
    final task = _find(id);
    if (task == null || task.status != DownloadStatus.paused) return;
    _setStatus(id, DownloadStatus.waiting);
    _kick();
  }

  void cancel(String id) {
    final task = _find(id);
    if (task == null) return;

    if (id == _currentId && task.status == DownloadStatus.downloading) {
      _interrupts[id] = _Interrupt.cancel;
      unawaited(_service.cancel(id));
    } else if (task.isActive && task.status != DownloadStatus.saving) {
      _update(id, (t) => t.copyWith(status: DownloadStatus.canceled, clearError: true));
      _persist();
      unawaited(_service.discard(id));
    }
  }

  /// Manual retry of a failed or canceled task. A failed task resumes from its
  /// partial files; a canceled one starts clean.
  void retry(String id) {
    final task = _find(id);
    if (task == null || task.isActive || task.status == DownloadStatus.completed) {
      return;
    }
    _update(id, (_) => task.restarted());
    _persist();
    _kick();
  }

  void remove(String id) {
    final task = _find(id);
    if (task == null) return;
    state = state.where((t) => t.id != id).toList();
    _persist();
    if (task.status != DownloadStatus.completed) unawaited(_service.discard(id));
  }

  void clearFinished() {
    final removed = state.where((t) => !t.isActive).toList();
    state = state.where((t) => t.isActive).toList();
    _persist();
    for (final task in removed) {
      if (task.status != DownloadStatus.completed) {
        unawaited(_service.discard(task.id));
      }
    }
  }

  // ------------------------------------------------------------ queue worker

  void _kick() {
    if (_workerRunning) return; // one worker only
    unawaited(_runWorker());
  }

  Future<void> _runWorker() async {
    _workerRunning = true;
    var crashed = false;
    try {
      while (true) {
        final next = _nextRunnable();
        if (next == null) break;
        final backoff = await _process(next);
        if (backoff != null) await Future<void>.delayed(backoff);
      }
    } catch (error) {
      crashed = true;
      AppLog.error(_tag, 'Queue worker stopped unexpectedly', error);
    } finally {
      _workerRunning = false;
    }

    // No awaits between the flag reset and this check, so nothing can slip in.
    if (!crashed && _nextRunnable() != null) {
      _kick();
    } else {
      unawaited(_service.keepAliveStop());
    }
  }

  /// The oldest waiting/recovering task (the list is newest first).
  DownloadTask? _nextRunnable() {
    final index = state.lastIndexWhere((t) => t.isRunnable);
    return index < 0 ? null : state[index];
  }

  /// Runs one task. Returns how long to wait before the next one, if the task
  /// is going to be retried.
  Future<Duration?> _process(DownloadTask task) async {
    final id = task.id;
    _currentId = id;
    _interrupts.remove(id);
    Duration? backoff;
    Timer? stallTimer;
    StreamSubscription<DownloadProgress>? progressSub;

    try {
      AppLog.info(
        _tag,
        'Start id=$id site=${task.platform} attempt=${task.attempts + 1}',
      );
      _update(id, (t) => t.copyWith(status: DownloadStatus.downloading, clearError: true));
      _persist();
      unawaited(_service.keepAlive(_notificationText()));

      void armStallTimer() {
        stallTimer?.cancel();
        stallTimer = Timer(_config.stallTimeout, () {
          AppLog.warn(_tag, 'No progress, stopping id=$id');
          _interrupts.putIfAbsent(id, () => _Interrupt.stall);
          unawaited(_service.cancel(id));
        });
      }

      armStallTimer();
      progressSub = _service.progress.where((p) => p.taskId == id).listen((p) {
        armStallTimer();
        if (p.percent < 0) return;
        _update(
          id,
          (t) => t.copyWith(
            progress: (p.percent / 100).clamp(0.0, 1.0).toDouble(),
            etaSeconds: p.etaSeconds,
          ),
        );
      });

      final file = await _service.download(
        taskId: id,
        url: task.url,
        formatSelector: task.formatSelector,
        audioOnly: task.audioOnly,
      );
      stallTimer?.cancel();

      // yt-dlp only returns a file after it renamed the .part files, so this
      // file is complete. It is copied to Downloads through MediaStore, which
      // keeps it hidden (IS_PENDING) until the copy has fully succeeded.
      _update(id, (t) => t.copyWith(status: DownloadStatus.saving, progress: 1));
      final mime = mimeForExtension(file.extension);
      final uri = await _storage.saveToDownloads(
        sourcePath: file.path,
        fileName: '${sanitizeFileName(task.title)}.${file.extension}',
        mimeType: mime,
      );
      _update(
        id,
        (t) => t.copyWith(
          status: DownloadStatus.completed,
          savedUri: uri,
          mimeType: mime,
          progress: 1,
          attempts: 0,
          clearError: true,
        ),
      );
      unawaited(_service.discard(id)); // temp copy no longer needed
      AppLog.info(_tag, 'Completed id=$id');
    } catch (error) {
      backoff = _handleFailure(task, error);
    } finally {
      stallTimer?.cancel();
      await progressSub?.cancel();
      _interrupts.remove(id);
      _currentId = null;
      _persist();
    }
    return backoff;
  }

  Duration? _handleFailure(DownloadTask task, Object error) {
    final id = task.id;
    final interrupt = _interrupts.remove(id);

    if (interrupt == _Interrupt.pause) {
      AppLog.info(_tag, 'Paused id=$id');
      _update(id, (t) => t.copyWith(status: DownloadStatus.paused, clearError: true));
      return null;
    }
    if (interrupt == _Interrupt.cancel) {
      AppLog.info(_tag, 'Canceled id=$id');
      _update(id, (t) => t.copyWith(status: DownloadStatus.canceled, clearError: true));
      unawaited(_service.discard(id));
      return null;
    }

    final stalled = interrupt == _Interrupt.stall;
    final kind = stalled ? ErrorKind.retryable : classifyError(error);
    final message = stalled ? 'The download stalled.' : describeError(error);
    AppLog.error(_tag, 'Failed id=$id kind=${kind.name}', error);

    final attempts = (_find(id) ?? task).attempts;
    if (kind == ErrorKind.retryable && attempts < _config.maxRetries) {
      final next = attempts + 1;
      _update(
        id,
        (t) => t.copyWith(
          status: DownloadStatus.recovering,
          attempts: next,
          error: message,
        ),
      );
      return _config.delayFor(next);
    }

    _update(id, (t) => t.copyWith(status: DownloadStatus.failed, error: message));
    // A permanently invalid link has nothing worth resuming. For other
    // failures the partial files stay so a manual retry continues from them.
    if (kind == ErrorKind.permanent) unawaited(_service.discard(id));
    return null;
  }

  // ------------------------------------------------------------ helpers

  /// After a restart, anything that was running is resumed by the worker.
  DownloadTask _recover(DownloadTask task) {
    final interrupted = task.status == DownloadStatus.downloading ||
        task.status == DownloadStatus.saving ||
        task.status == DownloadStatus.recovering;
    if (!interrupted) return task;
    AppLog.info(_tag, 'Recovering id=${task.id}');
    return task.copyWith(
      status: DownloadStatus.recovering,
      attempts: 0,
      clearError: true,
    );
  }

  String _notificationText() {
    final waiting = state.where((t) => t.isRunnable).length;
    return waiting > 0 ? 'Downloading · $waiting more in queue' : 'Downloading…';
  }

  DownloadTask? _find(String id) {
    for (final task in state) {
      if (task.id == id) return task;
    }
    return null;
  }

  void _setStatus(String id, DownloadStatus status) {
    _update(id, (t) => t.copyWith(status: status, clearError: true));
    _persist();
  }

  void _update(String id, DownloadTask Function(DownloadTask) change) {
    state = [
      for (final task in state)
        if (task.id == id) change(task) else task,
    ];
  }

  void _persist() => unawaited(ref.read(downloadsStoreProvider).save(state));
}

final downloadsControllerProvider =
    NotifierProvider<DownloadsController, List<DownloadTask>>(
  DownloadsController.new,
);
