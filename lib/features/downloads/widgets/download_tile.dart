import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_downloader/core/utils/formatters.dart';
import 'package:youtube_downloader/domain/download_task.dart';
import 'package:youtube_downloader/features/downloads/download_actions.dart';
import 'package:youtube_downloader/features/downloads/download_config.dart';
import 'package:youtube_downloader/features/downloads/downloads_controller.dart';

class DownloadTile extends ConsumerWidget {
  const DownloadTile({super.key, required this.task});

  final DownloadTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final controller = ref.read(downloadsControllerProvider.notifier);
    final maxRetries = ref.read(downloadConfigProvider).maxRetries;

    final showsProgress = task.status == DownloadStatus.downloading ||
        task.status == DownloadStatus.saving ||
        task.status == DownloadStatus.recovering;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Material(
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _onTap(context, ref),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 96,
                    height: 64,
                    child: task.thumbnailUrl == null
                        ? _fallback(scheme)
                        : CachedNetworkImage(
                            imageUrl: task.thumbnailUrl!,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => _fallback(scheme),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${task.platform} · ${task.optionLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _statusText(task, maxRetries),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: task.status == DownloadStatus.failed
                              ? scheme.error
                              : scheme.primary,
                        ),
                      ),
                      if (showsProgress ||
                          (task.status == DownloadStatus.paused &&
                              task.progress > 0)) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            minHeight: 6,
                            value: _progressValue(task),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                _Actions(task: task, controller: controller),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double? _progressValue(DownloadTask task) {
    if (task.status == DownloadStatus.paused) return task.progress;
    if (task.status == DownloadStatus.saving) return null;
    if (task.status == DownloadStatus.downloading && task.progress > 0) {
      return task.progress;
    }
    return null; // indeterminate
  }

  Widget _fallback(ColorScheme scheme) => ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: Icon(task.audioOnly ? Icons.audiotrack : Icons.videocam),
      );

  Future<void> _onTap(BuildContext context, WidgetRef ref) =>
      openDownload(context, ref, task);

  String _statusText(DownloadTask task, int maxRetries) {
    return switch (task.status) {
      DownloadStatus.waiting => 'Waiting in queue…',
      DownloadStatus.downloading => [
          task.progress > 0
              ? 'Downloading ${(task.progress * 100).toStringAsFixed(0)}%'
              : 'Starting…',
          if (task.etaSeconds != null && task.etaSeconds! > 0)
            '${formatDuration(Duration(seconds: task.etaSeconds!))} left',
        ].join(' · '),
      DownloadStatus.saving => 'Saving to Downloads…',
      DownloadStatus.paused => 'Paused · tap to resume',
      DownloadStatus.recovering => task.error == null
          ? 'Resuming…'
          : '${task.error} Retrying (${task.attempts}/$maxRetries)…',
      DownloadStatus.completed => 'Saved · tap to open',
      DownloadStatus.failed => '${task.error ?? 'Failed'} · tap to retry',
      DownloadStatus.canceled => 'Canceled · tap to retry',
    };
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.task, required this.controller});

  final DownloadTask task;
  final DownloadsController controller;

  @override
  Widget build(BuildContext context) {
    if (task.status == DownloadStatus.saving) {
      return const SizedBox(
        width: 48,
        height: 48,
        child: Padding(
          padding: EdgeInsets.all(14),
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }

    if (!task.isActive) {
      return IconButton(
        tooltip: 'Remove from list',
        icon: const Icon(Icons.delete_outline),
        onPressed: () => controller.remove(task.id),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        task.status == DownloadStatus.paused
            ? IconButton(
                tooltip: 'Resume',
                icon: const Icon(Icons.play_arrow_rounded),
                onPressed: () => controller.resume(task.id),
              )
            : IconButton(
                tooltip: 'Pause',
                icon: const Icon(Icons.pause_rounded),
                onPressed: () => controller.pause(task.id),
              ),
        IconButton(
          tooltip: 'Cancel',
          icon: const Icon(Icons.close),
          onPressed: () => controller.cancel(task.id),
        ),
      ],
    );
  }
}
