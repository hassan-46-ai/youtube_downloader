import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tunable queue behaviour (overridden in tests so they run instantly).
class DownloadConfig {
  const DownloadConfig({
    this.maxRetries = 5,
    this.retryDelays = const [
      Duration(seconds: 3),
      Duration(seconds: 8),
      Duration(seconds: 20),
      Duration(seconds: 45),
      Duration(seconds: 90),
    ],
    this.stallTimeout = const Duration(minutes: 5),
  });

  /// Automatic retries after a network-type failure, before giving up.
  final int maxRetries;

  /// Wait before retry number 1, 2, 3 ... (the last value repeats).
  final List<Duration> retryDelays;

  /// No progress at all for this long means the download is stuck.
  final Duration stallTimeout;

  Duration delayFor(int attempt) {
    final index = (attempt - 1).clamp(0, retryDelays.length - 1).toInt();
    return retryDelays[index];
  }
}

final downloadConfigProvider = Provider<DownloadConfig>(
  (ref) => const DownloadConfig(),
);
