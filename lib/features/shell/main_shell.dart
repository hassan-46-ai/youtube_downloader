import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_downloader/core/theme/app_theme.dart';
import 'package:youtube_downloader/features/download/download_page.dart';
import 'package:youtube_downloader/features/downloads/downloads_controller.dart';
import 'package:youtube_downloader/features/downloads/downloads_page.dart';
import 'package:youtube_downloader/features/home/home_page.dart';
import 'package:youtube_downloader/features/shell/shell_providers.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(shellIndexProvider);
    final activeDownloads = ref.watch(
      downloadsControllerProvider.select(
        (tasks) => tasks.where((t) => t.isInQueue).length,
      ),
    );
    final shell = ref.read(shellIndexProvider.notifier);

    return PopScope(
      canPop: index == ShellIndex.download,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.select(ShellIndex.download);
      },
      child: Scaffold(
        body: IndexedStack(
          index: index,
          children: const [DownloadPage(), HomePage(), DownloadsPage()],
        ),
        bottomNavigationBar: _BottomBar(
          index: index,
          onSelect: shell.select,
          libraryBadge: activeDownloads,
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.index,
    required this.onSelect,
    required this.libraryBadge,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final int libraryBadge;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.navBar,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              _NavItem(
                icon: Icons.download_rounded,
                label: 'Download',
                selected: index == ShellIndex.download,
                onTap: () => onSelect(ShellIndex.download),
              ),
              _NavItem(
                icon: Icons.explore_outlined,
                label: 'Discover',
                selected: index == ShellIndex.discover,
                onTap: () => onSelect(ShellIndex.discover),
              ),
              _NavItem(
                icon: Icons.video_library_outlined,
                label: 'Library',
                badge: libraryBadge,
                selected: index == ShellIndex.library,
                onTap: () => onSelect(ShellIndex.library),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.cyan : AppColors.muted;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Material(
          color: selected ? AppColors.selected : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Badge(
                    isLabelVisible: badge > 0,
                    label: Text('$badge'),
                    child: Icon(icon, size: 24, color: color),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
