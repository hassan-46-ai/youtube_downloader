# Media Saver - final project

Download videos and audio from YouTube, Shorts, Facebook, Instagram, TikTok, X and more.
Sequential queue, crash recovery with resume, background downloads, in-app login for
sensitive / private posts.

This folder is your Flutter project with every changed file already in place:

    lib/ test/ pubspec.yaml analysis_options.yaml
    android/app/build.gradle.kts
    android/app/src/main/AndroidManifest.xml
    android/app/src/main/kotlin/com/example/youtube_downloader/{MainActivity,YtDlpBridge,DownloadService}.kt

It does NOT contain the generated Android scaffolding (Gradle wrapper, icons, settings files):
those must match your Flutter version, so keep the ones your own Flutter created.

## Install over your existing project (PowerShell)

    cd C:\Users\hassa\Desktop
    Remove-Item .\youtube_downloader\lib  -Recurse -Force
    Remove-Item .\youtube_downloader\test -Recurse -Force -ErrorAction SilentlyContinue
    Expand-Archive -Path "<path to media_saver_final.zip>" -DestinationPath . -Force

(The zip contains a folder named youtube_downloader, so it lands on top of your project.)
Deleting lib\ first matters: old files from earlier versions would break the build.

## Build

    cd .\youtube_downloader
    flutter clean
    flutter pub get
    dart run flutter_native_splash:create
    flutter test
    flutter build apk --debug
    flutter install

Release APK (smaller, one per CPU type):  flutter build apk --split-per-abi

See TESTING.md for the phone test checklist and CHANGES.md for what is inside.

## Notes
- If a site stops working: Download tab > update icon (downloads the newest yt-dlp).
- Private / sensitive posts: Download tab > account icon > log in.
- The yt-dlp library (youtubedl-android) is GPL-3.0: distributing the app means releasing its
  source under GPL. Google Play usually rejects YouTube downloaders.
