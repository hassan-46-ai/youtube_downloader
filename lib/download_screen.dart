import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class DownloadScreen extends StatefulWidget {
  const DownloadScreen({super.key});

  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  final TextEditingController _urlController = TextEditingController();

  String videoTitle = '';
  String author = '';
  String videoID = '';

  bool _downloading = false;
  double progress = 0;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> getVideoInfo(String url) async {
    if (url.trim().isEmpty) {
      setState(() {
        videoTitle = '';
        author = '';
        videoID = '';
      });
      return;
    }

    try {
      final yt = YoutubeExplode();
      final video = await yt.videos.get(url);

      setState(() {
        videoTitle = video.title;
        author = video.author;
        videoID = video.id.value;
      });

      yt.close();
    } catch (_) {
      setState(() {
        videoTitle = '';
        author = '';
        videoID = '';
      });
    }
  }

  Future<void> downloadVideo(String url) async {
    if (url.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please paste a YouTube URL first.")),
      );
      return;
    }

    // Request storage permission
    var permission = await Permission.storage.request();
    if (!permission.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Storage permission denied.")),
      );
      return;
    }

    try {
      setState(() {
        _downloading = true;
        progress = 0;
      });

      final yt = YoutubeExplode();
      print("1");

      final video = await yt.videos.get(url);
      print("2");

      final manifest = await yt.videos.streamsClient.getManifest(video.id);
      print("3");

      if (manifest.muxed.isEmpty) {
        throw Exception("No downloadable muxed stream found for this video.");
      }
      print("4");

      final streamInfo = manifest.muxed.withHighestBitrate();
      if (streamInfo == null) {
        throw Exception("No downloadable stream found.");
      }
      print("5");


      final stream = yt.videos.streamsClient.get(streamInfo);

      // Sanitize filename
      final safeTitle = video.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

      final downloads = Directory('/storage/emulated/0/Download');
      if (!downloads.existsSync()) {
        downloads.createSync(recursive: true);
      }

      final file = File('${downloads.path}/$safeTitle.mp4');
      if (file.existsSync()) file.deleteSync();

      final output = file.openWrite();

      final totalBytes = streamInfo.size?.totalBytes ?? 0;
      int downloadedBytes = 0;

      await for (final data in stream) {
        downloadedBytes += data.length;
        output.add(data);

        if (totalBytes > 0) {
          setState(() {
            progress = downloadedBytes / totalBytes;
          });
        }
      }

      await output.flush();
      await output.close();
      yt.close();

      setState(() => _downloading = false);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Downloaded successfully!\n${file.path}")),
      );
    } catch (e) {
      setState(() => _downloading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Download failed:\n$e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("YouTube Downloader"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: "Paste YouTube URL",
              ),
              onChanged: getVideoInfo,
            ),
            const SizedBox(height: 20),

            if (videoID.isNotEmpty)
              Image.network(
                "https://img.youtube.com/vi/$videoID/0.jpg",
                height: 220,
                fit: BoxFit.cover,
              ),

            const SizedBox(height: 20),
            Text(
              videoTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              author,
              style: const TextStyle(fontSize: 15),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _downloading
                    ? null
                    : () => downloadVideo(_urlController.text),
                icon: const Icon(Icons.download),
                label: const Text("Download Video"),
              ),
            ),

            const SizedBox(height: 25),

            if (_downloading) ...[
              LinearProgressIndicator(
                value: progress > 0 ? progress : null,
                minHeight: 12,
              ),
              const SizedBox(height: 10),
              Text("${(progress * 100).toStringAsFixed(1)}%"),
            ],
          ],
        ),
      ),
    );
  }
}
