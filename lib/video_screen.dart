import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';


class VideoScreen extends StatefulWidget {
  const VideoScreen({Key? key}) : super(key: key);

  @override
  _VideoScreenState createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  late YoutubePlayerController _controller;
  @override
  void initState()
  {
    _controller=YoutubePlayerController(initialVideoId:convertedURL('https://www.youtube.com/watch?v=I2ZNd60DOis'));
    super.initState();
  }
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer(
        builder: (context, watch, _) {

          return Container(color: Colors.black,
            child:
          Center(
            child: YoutubePlayerBuilder(player: YoutubePlayer(controller: _controller),
                builder: (context,player)
                {return YoutubePlayer(controller: _controller);}
            ),
          ),

          );
        },
      ),
    );


  }
  String convertedURL(url){
    return  YoutubePlayer.convertUrlToId(url).toString();
  }
}
