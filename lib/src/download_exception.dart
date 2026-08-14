enum DownloadErrorType {
  network,
  timeout,
  server,
  cancelled,
  storage,
  unknown,
}

class DownloadException implements Exception {
  final DownloadErrorType type;
  final String message;
  final int? statusCode;

  const DownloadException({
    required this.type,
    required this.message,
    this.statusCode,
  });

  @override
  String toString() {
    if (statusCode != null) {
      return 'DownloadException: $message '
          '(status: $statusCode)';
    }

    return 'DownloadException: $message';
  }
}
