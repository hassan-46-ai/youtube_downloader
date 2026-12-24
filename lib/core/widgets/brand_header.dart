import 'package:flutter/material.dart';
import 'package:youtube_downloader/core/theme/app_theme.dart';

/// Logo + "Clipstream" wordmark, with optional buttons on the right.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const BrandLogo(),
          const SizedBox(width: 12),
          const BrandWordmark(),
          const Spacer(),
          ...actions,
        ],
      ),
    );
  }
}

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.cyan,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(Icons.download_rounded, color: AppColors.onCyan, size: size * 0.55),
    );
  }
}

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.fontSize = 26});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Clip', style: TextStyle(color: Colors.white)),
          TextSpan(text: 'stream', style: TextStyle(color: AppColors.cyan)),
        ],
      ),
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
    );
  }
}
