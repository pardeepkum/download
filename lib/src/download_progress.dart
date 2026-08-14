class DownloadProgress {
  final int received;
  final int total;
  final double progress;
  final double speed;
  final Duration elapsed;

  const DownloadProgress({
    required this.received,
    required this.total,
    required this.progress,
    required this.speed,
    required this.elapsed,
  });

  double get speedInKB => speed / 1024;

  double get speedInMB => speed / (1024 * 1024);

  String get speedFormatted {
    if (speed < 1024) {
      return '${speed.toStringAsFixed(0)} B/s';
    }

    if (speed < 1024 * 1024) {
      return '${speedInKB.toStringAsFixed(1)} KB/s';
    }

    return '${speedInMB.toStringAsFixed(2)} MB/s';
  }

  String get receivedFormatted => formatBytes(received);

  String get totalFormatted => formatBytes(total);

  static String formatBytes(
    num bytes, {
    int decimals = 2,
  }) {
    if (bytes <= 0) {
      return '0 B';
    }

    const units = [
      'B',
      'KB',
      'MB',
      'GB',
      'TB',
    ];

    int index = 0;
    double value = bytes.toDouble();

    while (value >= 1024 && index < units.length - 1) {
      value /= 1024;
      index++;
    }

    return '${value.toStringAsFixed(decimals)} ${units[index]}';
  }
}
