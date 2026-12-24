# Install this version into your project

Unzip next to your project, open PowerShell in the unzipped folder (the one that contains
`lib\`, `test\` and `android_patch\`) and run (adjust $p if your project is elsewhere):

    $p = "C:\Users\hassa\Desktop\youtube_downloader"
    Remove-Item "$p\lib" -Recurse -Force
    Copy-Item .\lib  "$p\lib"  -Recurse
    Copy-Item .\test "$p\test" -Recurse -Force
    Copy-Item .\pubspec.yaml, .\analysis_options.yaml $p -Force

    $k = "$p\android\app\src\main\kotlin\com\example\youtube_downloader"
    Copy-Item .\android_patch\*.kt $k -Force
    Copy-Item .\android_patch\AndroidManifest.xml "$p\android\app\src\main\AndroidManifest.xml" -Force

That copies THREE Kotlin files (MainActivity.kt, YtDlpBridge.kt, DownloadService.kt) and
the manifest (it now declares the download service + permissions).

`android/app/build.gradle.kts` is unchanged from the previous version: it must still have
minSdk = 29, the packaging { jniLibs { useLegacyPackaging = true } } block and the two
io.github.junkfood02.youtubedl-android dependencies.

Then, from the project folder:

    flutter clean
    flutter pub get
    flutter test
    flutter build apk --debug          (or: flutter run)

Native code is not hot-reloaded: always stop the app and rebuild.

## Troubleshooting: MissingPluginException (... channel .../ytdlp)
The app is running a MainActivity that does not contain `YtDlpBridge(`.
1. Get-ChildItem android\app\src\main -Recurse -Filter "MainActivity*"   -> exactly ONE result.
2. It must contain `ytDlpBridge = YtDlpBridge(this, ...)`; the `package` line of all three .kt
   files must equal `namespace` in android/app/build.gradle.kts.
3. flutter clean, then run again.
