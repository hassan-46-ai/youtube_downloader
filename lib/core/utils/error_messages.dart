import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Turns any thrown object into a short message that is safe to show a user.
String describeError(Object error) {
  if (error.toString().toLowerCase().contains('no space left')) {
    return _storageMessage;
  }
  if (error is SocketException || error is HttpException) {
    return 'Network error. Please check your internet connection.';
  }
  if (error is TimeoutException) {
    return 'The request timed out. Please try again.';
  }
  if (error is MissingPluginException) {
    return 'The download engine is not installed in this build. Copy '
        'MainActivity.kt and YtDlpBridge.kt (SETUP_ANDROID.md, step 3), '
        'then stop the app and run it again with a full rebuild.';
  }
  if (error is PlatformException) {
    return _describeEngineError(error.message ?? '');
  }
  return error.toString().replaceFirst('Exception: ', '');
}

const _storageMessage =
    'Not enough storage space. Free some space, then tap to retry.';

String _describeEngineError(String raw) {
  final text = raw.toLowerCase();
  if (text.contains('no space left') || text.contains('enospc')) {
    return _storageMessage;
  }
  if (text.contains('no video could be found') ||
      text.contains('nsfw') ||
      text.contains('sensitive')) {
    return 'No video could be read from this post. If it is marked sensitive, '
        'log in to X: tap the account icon on the Download tab, sign in, '
        'then try again.';
  }
  if (text.contains('unsupported url')) {
    return "This link isn't supported. Open the video itself and copy its link.";
  }
  if (text.contains('login') ||
      text.contains('log in') ||
      text.contains('sign in') ||
      text.contains('cookies') ||
      text.contains('private') ||
      text.contains('age-restricted') ||
      text.contains('age restricted') ||
      text.contains('authentication')) {
    return 'This post needs a login (private, age-restricted or sensitive). '
        'Tap the account icon on the Download tab, sign in, then try again.';
  }
  if (text.contains('403') ||
      text.contains('429') ||
      text.contains('unable to extract')) {
    return 'The site blocked the request. Tap the update icon on the '
        'Download tab to update the engine, then try again.';
  }
  if (text.contains('unable to download') || text.contains('urlopen')) {
    return 'Network error. Please check your internet connection.';
  }
  if (raw.isEmpty) return 'Something went wrong. Please try again.';
  return raw.length > 220 ? '${raw.substring(0, 220)}…' : raw;
}
