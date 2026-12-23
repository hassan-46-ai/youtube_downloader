import 'package:flutter/material.dart';
import 'package:youtube_downloader/data.dart';
import 'package:youtube_downloader/widgits/custom_sliver_appbar.dart';
import 'package:youtube_downloader/widgits/video_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const CustomSliverAppBar(),
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 8),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final video = videos[index];
                return VideoCard(video: video);
              },
                  childCount: videos.length),

            ),
          ),
        ],
      ),
    );
  }
}
