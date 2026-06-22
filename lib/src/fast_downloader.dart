import 'dart:io';

import 'package:dio/dio.dart';

class FastDownloader {
  static final Dio _dio = Dio();

  /// Download file with progress callback
  static Future<File> download({
    required String url,
    required String savePath,
    Function(double progress)? onProgress,
  }) async {
    await _dio.download(
      url,
      savePath,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          final progress = received / total;
          onProgress?.call(progress);
        }
      },
    );

    return File(savePath);
  }
}