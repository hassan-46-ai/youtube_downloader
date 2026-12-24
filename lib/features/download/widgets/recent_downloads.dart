import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_downloader/core/theme/app_theme.dart';
import 'package:youtube_downloader/domain/download_task.dart';
import 'package:youtube_downloader/features/downloads/download_actions.dart';
import 'package:youtube_downloader/features/downloads/downloads_controller.dart';
import 'package:youtube_downloader/features/shell/shell_providers.dart';

/// The three latest downloads, shown on the Download tab.
class RecentDownloads extends ConsumerWidget {
  const RecentDownloads({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(downloadsControllerProvider);
    if (tasks.isEmpty) return const SizedBox.shrink();
    final recent = tasks.take(3).toList(); // the list is newest first

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Recent downloads',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            TextButton(
              onPressed: () =>
                  ref.read(shellIndexProvider.notifier).select(ShellIndex.library),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('View all', style: TextStyle(fontWeight: FontWeight.w700)),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < recent.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _RecentRow(task: recent[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentRow extends ConsumerWidget {
  const _RecentRow({required this.task});

  final DownloadTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(downloadsControllerProvider.notifier);

    return InkWell(
      onTap: () => openDownload(context, ref, task),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 94,
                height: 56,
                child: task.thumbnailUrl == null
                    ? const ColoredBox(
                        color: AppColors.cardHigh,
                        child: Icon(Icons.movie_outlined, color: AppColors.muted),
                      )
                    : CachedNetworkImage(
                        imageUrl: task.thumbnailUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const ColoredBox(
                          color: AppColors.cardHigh,
                          child: Icon(Icons.movie_outlined, color: AppColors.muted),
                        ),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${task.platform} · ${task.optionLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _StatusIcon(task: task),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz, color: AppColors.muted),
              onSelected: (value) {
                switch (value) {
                  case 'open':
                    openDownload(context, ref, task);
                  case 'cancel':
                    controller.cancel(task.id);
                  case 'remove':
                    controller.remove(task.id);
                }
              },
              itemBuilder: (_) => [
                if (task.status == DownloadStatus.completed)
                  const PopupMenuItem(value: 'open', child: Text('Open')),
                if (task.isActive)
                  const PopupMenuItem(value: 'cancel', child: Text('Cancel')),
                if (!task.isActive)
                  const PopupMenuItem(value: 'remove', child: Text('Remove from list')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.task});

  final DownloadTask task;

  @override
  Widget build(BuildContext context) {
    switch (task.status) {
      case DownloadStatus.completed:
        return _circle(AppColors.successBackground, Icons.check, AppColors.success);
      case DownloadStatus.failed:
      case DownloadStatus.canceled:
        return _circle(
          AppColors.danger.withValues(alpha: 0.15),
          Icons.error_outline,
          AppColors.danger,
        );
      case DownloadStatus.paused:
        return _circle(AppColors.cardHigh, Icons.pause, AppColors.muted);
      default:
        return SizedBox(
          width: 36,
          height: 36,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: CircularProgressIndicator(
              strokeWidth: 3,
              value: task.status == DownloadStatus.downloading && task.progress > 0
                  ? task.progress
                  : null,
            ),
          ),
        );
    }
  }

  Widget _circle(Color background, IconData icon, Color color) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, size: 18, color: color),
    );
  }
}
