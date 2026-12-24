import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_downloader/core/utils/app_log.dart';
import 'package:youtube_downloader/domain/download_task.dart';

/// Persists the download queue and history between app launches.
///
/// It only stores and loads. Deciding what to do with unfinished tasks
/// (recovery) is the job of DownloadsController.
class DownloadsStore {
  DownloadsStore(this._prefs);

  static const _key = 'downloads_history';

  final SharedPreferences _prefs;

  List<DownloadTask> load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      final tasks = <DownloadTask>[];
      for (final item in list) {
        try {
          tasks.add(DownloadTask.fromJson(Map<String, dynamic>.from(item as Map)));
        } catch (error) {
          // One unreadable entry must not wipe the whole queue.
          AppLog.warn('Store', 'Skipped an unreadable task: ${error.runtimeType}');
        }
      }
      return tasks;
    } catch (error) {
      AppLog.error('Store', 'Could not read the saved queue', error);
      return [];
    }
  }

  Future<void> save(List<DownloadTask> tasks) {
    final encoded = jsonEncode(tasks.map((t) => t.toJson()).toList());
    return _prefs.setString(_key, encoded);
  }
}
