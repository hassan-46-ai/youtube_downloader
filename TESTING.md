# Test plan (run on a real phone, USB debugging on)

Package id: com.example.youtube_downloader. Live logs in a second window:

    adb logcat -s flutter YtDlpBridge DownloadService

Automated (no phone needed):   flutter test
Covers: scenario 1 (5 downloads, one at a time, in order), duplicate protection,
scenario 3/4 logic (recovery of an interrupted task), retries with a maximum, no retry for an
invalid link, queue keeps moving after a failure.

## On the phone
1. Queue: on the Download tab add 5 links quickly. Library must show 1 "Downloading", 4 "Waiting in
   queue", then they run in the order added.
2. While one downloads, add 2 more. They join the end of the queue; still only one runs.
3. Force-close mid-download:
       adb shell am force-stop com.example.youtube_downloader
4. Reopen the app: the unfinished item shows "Resuming…" and continues by itself. In logcat you
   should see "Recovering id=..." then "Start id=...". The bar continues near where it stopped
   when the site supports ranges (plain files, most DASH/HLS).
5. Network loss: during a download run
       adb shell cmd connectivity airplane-mode enable
   wait 30 s, then ... disable. The item shows "<error> Retrying (n/5)…" and finishes after
   reconnecting. If you stay offline for ~3 minutes it ends as "Failed ... tap to retry";
   tapping retry resumes from the partial file.
6. A source that does not support Range: use a link whose server ignores ranges. yt-dlp then
   restarts that file by itself ("Unable to resume") and the download still completes.
7. Low storage: fill the phone, e.g.
       adb shell dd if=/dev/zero of=/sdcard/fill.bin bs=1M count=<free MB minus 20>
   Download: expect "Not enough storage space..." and NO file in Downloads. Delete fill.bin
   (adb shell rm /sdcard/fill.bin) and tap the item to retry.
8. Open completed files from the Library tab and from the Files app (Downloads/YouTube Downloader):
   they must play fully.
9. Failed/canceled items must not exist in Downloads: check the Files app after tests 5-7.
10. While downloading, scroll the Home feed and switch tabs: the UI must stay smooth.

Background: with a download running, press Home, lock the screen for a few minutes, return.
The notification "Media Saver - Downloading" should stay, and the download should have progressed.
