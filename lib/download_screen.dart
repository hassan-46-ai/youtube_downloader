import 'package:flutter/material.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class DownloadScreen extends StatefulWidget {
  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  final TextEditingController _urlTextFieldController = TextEditingController();
  String videoTitle = '';
  String auther = '';
  String videoID = '';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextField(
              controller: _urlTextFieldController,
              onChanged: (val) {
                getVideoInfo(val);
              },
              decoration: const InputDecoration(label: Text('paste url here ')),
            ),
            Image.network('https://img.youtube.com/vi/$videoID/0.jpg',height: 250,),
            Text("$videoTitle\n$auther"),
            TextButton.icon(onPressed: (){},
                icon:const Icon(Icons.download),
                label: Text('Start Download'),style: TextButton.styleFrom(foregroundColor: Colors.lightBlue),)
          ],
        ),
      ),
    );
  }

  Future<void> getVideoInfo(url) async {
    var youtubeinfo = YoutubeExplode();
    var video = await youtubeinfo.videos.get(url);

    setState(() {
      videoTitle = video.title;
      auther = video.author.toString();
      videoID=video.id.toString();
    });
  }
}
