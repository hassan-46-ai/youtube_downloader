import 'package:flutter/services.dart';

/// Decides what the queue does after a failure.
enum ErrorKind {
  /// Network drop, timeout, server hiccup: retry automatically (limited).
  retryable,

  /// The link itself is the problem (unsupported, private, removed...). Never auto-retried.
  permanent,

  /// The phone is out of space. Needs the user; the partial file is kept.
  storage,
}

ErrorKind classifyError(Object error) {
  final text = (error is PlatformException ? (error.message ?? '') : error.toString())
      .toLowerCase();

  if (text.contains('no space left') ||
      text.contains('enospc') ||
      text.contains('not enough space')) {
    return ErrorKind.storage;
  }

  const permanentMarkers = [
    'unsupported url',
    'video unavailable',
    'is private',
    'private video',
    'has been removed',
    'does not exist',
    'not available',
    'sign in',
    'log in',
    'login',
    'nsfw',
    'no video could be found',
    'age-restricted',
    'age restricted',
    'members-only',
    'copyright',
    'unable to extract',
    'requested format is not available',
    'http error 404',
    'http error 410',
    'permission denied',
    'eacces',
  ];
  if (permanentMarkers.any(text.contains)) return ErrorKind.permanent;

  return ErrorKind.retryable;
}
