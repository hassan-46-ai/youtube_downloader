import 'package:flutter/material.dart';
import 'package:flutter_riverpod/src/provider.dart';
import 'package:youtube_downloader/data.dart';
import 'package:youtube_downloader/main_page.dart';
import 'package:youtube_downloader/video_screen.dart';

class VideoCard extends StatelessWidget {
  final Video video;
  const VideoCard({Key? key, required this.video}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.read(selectedVideoProvider).state = video;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) =>const VideoScreen()),
        );
      },
      child: (Column(
        children: [
          Stack(
            children: [
              Image.network(
                video.thumbnailUrl,
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(video.duration),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(15.0),
            child: Row(
              children: [
                CircleAvatar(
                  foregroundImage: NetworkImage(video.channel.channelImageUrl),
                ),
                const SizedBox(width: 30),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: Text(video.title)),

                      Flexible(child: Text(video.channel.channelName)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      )),
    );
  }
}
