# Media Saver - reliable downloads

## Problems found in the previous version
1. DownloadsController.start() launched every download immediately -> N parallel yt-dlp processes.
2. Partial files were kept in cacheDir (Android may clear it) and the native code deleted ALL of
   them after ANY error -> nothing could ever be resumed.
3. The queue was saved only when a task ended, and on launch every unfinished task was turned into
   "Interrupted / failed" -> no recovery.
4. No Paused / Recovering states, no retry limit, no stall detection.
5. Nothing kept the process alive in the background.

## Changed files
Dart:  lib/features/downloads/downloads_controller.dart (rewritten: queue + recovery + retries)
       lib/features/downloads/download_config.dart (new)  lib/features/downloads/widgets/download_tile.dart
       lib/features/downloads/download_actions.dart       lib/features/shell/main_shell.dart
       lib/domain/download_task.dart                      lib/data/downloads_store.dart
       lib/data/ytdlp_service.dart                        lib/core/utils/error_kind.dart (new)
       lib/core/utils/app_log.dart (new)                  lib/core/utils/error_messages.dart
       test/downloads_controller_test.dart (new)
Android: android_patch/YtDlpBridge.kt, MainActivity.kt, DownloadService.kt (new), AndroidManifest.xml
Unchanged: UI design, MethodChannel saveToDownloads / openUri, MediaStore saving, formats.

## Also included from the previous step
In-app login for X / Instagram / Facebook (account icon on the Download tab) for sensitive or
private posts.
