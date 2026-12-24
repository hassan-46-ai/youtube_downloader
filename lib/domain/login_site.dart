import 'package:flutter/material.dart';

/// Sites where logging in unlocks private / sensitive / age-restricted posts.
/// `key` must match the keys in YtDlpBridge.kt.
enum LoginSite {
  x('x', 'X (Twitter)', 'Sensitive posts and videos', Icons.alternate_email),
  instagram('instagram', 'Instagram', 'Private-ish reels and stories', Icons.camera_alt_outlined),
  facebook('facebook', 'Facebook', 'Friends-only and restricted videos', Icons.facebook_outlined);

  const LoginSite(this.key, this.label, this.description, this.icon);

  final String key;
  final String label;
  final String description;
  final IconData icon;
}
