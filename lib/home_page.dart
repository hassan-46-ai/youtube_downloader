import 'package:flutter/material.dart';
import 'package:youtube_downloader/widgits/custom_sliver_appbar.dart';

class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    return (Scaffold(
      body: CustomScrollView(
        slivers: [ CustomSliverAppBar()
          
        ],
      ),
    ));
  }
}
