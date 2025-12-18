import 'package:flutter/material.dart';

class CustomSliverAppBar extends StatelessWidget {
  const CustomSliverAppBar({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return (SliverAppBar(
      floating: true,
      leadingWidth: 50,
      leading: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Image.network(
          'https://upload.wikimedia.org/wikipedia/commons/4/42/YouTube_icon_%282013-2017%29.png',
        ),
      ),
      actions: [
        IconButton(onPressed: () {}, icon: const Icon(Icons.cast)),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.notifications_outlined),
        ),
        IconButton(onPressed: () {}, icon: const Icon(Icons.search)),
        IconButton(
          onPressed: () {},
          icon: const CircleAvatar(
            foregroundImage: NetworkImage(
              'https://upload.wikimedia.org/wikipedia/commons/4/42/YouTube_icon_%282013-2017%29.png',
            ),
          ),
        ),
      ],
    ));
  }
}
