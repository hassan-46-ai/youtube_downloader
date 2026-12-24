import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_downloader/core/providers.dart';
import 'package:youtube_downloader/core/utils/error_messages.dart';
import 'package:youtube_downloader/domain/login_site.dart';
import 'package:youtube_downloader/features/accounts/accounts_providers.dart';
import 'package:youtube_downloader/features/download/media_providers.dart';

Future<void> showAccountsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const _AccountsSheet(),
  );
}

class _AccountsSheet extends ConsumerWidget {
  const _AccountsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final loggedIn =
        ref.watch(loggedInSitesProvider).valueOrNull ?? const <String>{};

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Accounts',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sensitive, private and age-restricted posts only load when you '
              'are logged in. Your login stays on this device and is only used '
              'to download.',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            for (final site in LoginSite.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(site.icon),
                title: Text(site.label),
                subtitle: Text(
                  loggedIn.contains(site.key)
                      ? 'Logged in'
                      : site.description,
                ),
                trailing: loggedIn.contains(site.key)
                    ? TextButton(
                        onPressed: () => _logout(ref, site),
                        child: const Text('Log out'),
                      )
                    : FilledButton.tonal(
                        onPressed: () => _login(context, ref, site),
                        child: const Text('Log in'),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _login(
    BuildContext context,
    WidgetRef ref,
    LoginSite site,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ok = await ref.read(ytDlpServiceProvider).login(site.key);
      ref.invalidate(loggedInSitesProvider);
      if (ok) {
        // Re-read any link that failed before the login.
        ref.invalidate(mediaInfoProvider);
        messenger.showSnackBar(
          SnackBar(content: Text('Logged in to ${site.label}. Try your link again.')),
        );
      }
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }

  Future<void> _logout(WidgetRef ref, LoginSite site) async {
    await ref.read(ytDlpServiceProvider).logout(site.key);
    ref.invalidate(loggedInSitesProvider);
  }
}
