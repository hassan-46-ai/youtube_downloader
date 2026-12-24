import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_downloader/core/providers.dart';
import 'package:youtube_downloader/domain/download_task.dart';
import 'package:youtube_downloader/domain/media_info.dart';
import 'package:youtube_downloader/features/downloads/downloads_controller.dart';
import 'package:youtube_downloader/features/shell/shell_providers.dart';

/// Adds a download to the queue and shows a snackbar with a shortcut to the Library tab.
void startDownloadWithFeedback(
  BuildContext context,
  WidgetRef ref,
  MediaInfo media,
  QualityOption option,
) {
  final added =
      ref.read(downloadsControllerProvider.notifier).start(media, option);

  // Read everything from `ref` before navigating: the calling widget may be
  // disposed as soon as a page is popped.
  final shell = ref.read(shellIndexProvider.notifier);
  final navigator = Navigator.of(context);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(added ? 'Added to the download queue' : 'Already in the queue'),
      action: SnackBarAction(
        label: 'View',
        onPressed: () {
          shell.select(ShellIndex.library);
          navigator.popUntil((route) => route.isFirst);
        },
      ),
    ),
  );
}

/// What tapping a download does: open it, retry it or resume it.
Future<void> openDownload(
  BuildContext context,
  WidgetRef ref,
  DownloadTask task,
) async {
  final controller = ref.read(downloadsControllerProvider.notifier);
  switch (task.status) {
    case DownloadStatus.completed:
      final uri = task.savedUri;
      if (uri == null) return;
      final opened = await ref.read(nativeStorageProvider).open(
            uri: uri,
            mimeType:
                task.mimeType ?? (task.audioOnly ? 'audio/mp4' : 'video/mp4'),
          );
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open the file. It may have been moved or deleted.',
            ),
          ),
        );
      }
    case DownloadStatus.failed || DownloadStatus.canceled:
      controller.retry(task.id);
    case DownloadStatus.paused:
      controller.resume(task.id);
    default:
      break;
  }
}
