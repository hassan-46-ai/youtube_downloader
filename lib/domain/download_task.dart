/// Life cycle of a download.
///
/// waiting -> downloading -> saving -> completed
///                |-> paused (by the user, resumes later)
///                |-> recovering (after a restart or a network error, will retry)
///                |-> failed / canceled
enum DownloadStatus {
  waiting,
  downloading,
  saving,
  paused,
  recovering,
  completed,
  failed,
  canceled,
}

DownloadStatus _statusFromName(String name) {
  // History saved by older versions used "queued".
  if (name == 'queued') return DownloadStatus.waiting;
  return DownloadStatus.values.byName(name);
}

class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    required this.author,
    required this.platform,
    required this.optionLabel,
    required this.formatSelector,
    required this.audioOnly,
    required this.createdAt,
    this.thumbnailUrl,
    this.status = DownloadStatus.waiting,
    this.progress = 0,
    this.etaSeconds,
    this.error,
    this.savedUri,
    this.mimeType,
    this.attempts = 0,
  });

  final String id;
  final String url;
  final String title;
  final String author;
  final String platform;
  final String optionLabel;
  final String formatSelector;
  final bool audioOnly;
  final DateTime createdAt;
  final String? thumbnailUrl;
  final DownloadStatus status;
  final double progress;
  final int? etaSeconds;
  final String? error;
  final String? savedUri;
  final String? mimeType;

  /// Automatic retries used so far (reset when the user retries manually).
  final int attempts;

  /// Not finished: still waiting, running, paused or about to be retried.
  bool get isActive =>
      status == DownloadStatus.waiting ||
      status == DownloadStatus.downloading ||
      status == DownloadStatus.saving ||
      status == DownloadStatus.recovering ||
      status == DownloadStatus.paused;

  /// The queue worker may pick this task up.
  bool get isRunnable =>
      status == DownloadStatus.waiting || status == DownloadStatus.recovering;

  /// Counts towards the "downloads running" badge.
  bool get isInQueue => isActive && status != DownloadStatus.paused;

  DownloadTask copyWith({
    DownloadStatus? status,
    double? progress,
    int? etaSeconds,
    String? error,
    bool clearError = false,
    String? savedUri,
    String? mimeType,
    int? attempts,
  }) {
    return DownloadTask(
      id: id,
      url: url,
      title: title,
      author: author,
      platform: platform,
      optionLabel: optionLabel,
      formatSelector: formatSelector,
      audioOnly: audioOnly,
      createdAt: createdAt,
      thumbnailUrl: thumbnailUrl,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      etaSeconds: etaSeconds ?? this.etaSeconds,
      error: clearError ? null : (error ?? this.error),
      savedUri: savedUri ?? this.savedUri,
      mimeType: mimeType ?? this.mimeType,
      attempts: attempts ?? this.attempts,
    );
  }

  /// The same task, reset so it can be run again.
  DownloadTask restarted() {
    return DownloadTask(
      id: id,
      url: url,
      title: title,
      author: author,
      platform: platform,
      optionLabel: optionLabel,
      formatSelector: formatSelector,
      audioOnly: audioOnly,
      createdAt: createdAt,
      thumbnailUrl: thumbnailUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'title': title,
        'author': author,
        'platform': platform,
        'optionLabel': optionLabel,
        'formatSelector': formatSelector,
        'audioOnly': audioOnly,
        'createdAt': createdAt.toIso8601String(),
        'thumbnailUrl': thumbnailUrl,
        'status': status.name,
        'progress': progress,
        'error': error,
        'savedUri': savedUri,
        'mimeType': mimeType,
        'attempts': attempts,
      };

  factory DownloadTask.fromJson(Map<String, dynamic> json) {
    return DownloadTask(
      id: json['id'] as String,
      url: json['url'] as String,
      title: json['title'] as String,
      author: json['author'] as String,
      platform: json['platform'] as String,
      optionLabel: json['optionLabel'] as String,
      formatSelector: json['formatSelector'] as String,
      audioOnly: json['audioOnly'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      thumbnailUrl: json['thumbnailUrl'] as String?,
      status: _statusFromName(json['status'] as String),
      progress: (json['progress'] as num).toDouble(),
      error: json['error'] as String?,
      savedUri: json['savedUri'] as String?,
      mimeType: json['mimeType'] as String?,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
    );
  }
}
