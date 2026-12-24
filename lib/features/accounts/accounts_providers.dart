import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_downloader/core/providers.dart';

/// Keys of the sites the user is currently logged in to.
final loggedInSitesProvider = FutureProvider.autoDispose<Set<String>>(
  (ref) => ref.watch(ytDlpServiceProvider).loggedInSites(),
);
