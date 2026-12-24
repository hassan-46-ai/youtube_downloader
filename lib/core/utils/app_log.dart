import 'package:flutter/foundation.dart';

/// Tiny logger. Output shows up in `adb logcat -s flutter` (also in release).
///
/// Never pass cookies, tokens or full URLs: URLs are reduced to host + path.
class AppLog {
  const AppLog._();

  static void info(String tag, String message) => _print('I', tag, message);

  static void warn(String tag, String message) => _print('W', tag, message);

  static void error(String tag, String message, [Object? error]) {
    final detail = error == null ? '' : ' (${error.runtimeType}: ${redact('$error')})';
    _print('E', tag, '$message$detail');
  }

  /// Removes query strings (where tokens usually live) from any URL in [text].
  static String redact(String text) {
    final redacted = text.replaceAllMapped(
      RegExp(r'(https?://[^\s?#]+)[?#]\S*'),
      (m) => '${m[1]}?…',
    );
    return redacted.length > 300 ? '${redacted.substring(0, 300)}…' : redacted;
  }

  static void _print(String level, String tag, String message) {
    debugPrint('[$level/$tag] $message');
  }
}
