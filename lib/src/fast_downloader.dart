import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import 'download_exception.dart';
import 'download_progress.dart';
import 'download_status.dart';

class FastDownloader {
  FastDownloader._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 10),
      sendTimeout: const Duration(seconds: 30),
    ),
  );

  /// Each download has its own CancelToken.
  static final Map<String, CancelToken> _cancelTokens = {};

  /// Returns currently active download IDs.
  static List<String> get activeDownloads {
    return List.unmodifiable(
      _cancelTokens.keys,
    );
  }

  /// Download a file.
  static Future<File> download({
    required String url,
    required String savePath,
    Map<String, dynamic>? headers,
    int retryCount = 2,
    Duration retryDelay = const Duration(seconds: 2),
    bool overwrite = true,
    String? downloadId,
    void Function(String id)? onStart,
    void Function(DownloadProgress progress)? onProgress,
    void Function(DownloadStatus status)? onStatus,
    void Function(File file)? onComplete,
    void Function(DownloadException error)? onError,
  }) async {
    final id = downloadId ?? _generateDownloadId();

    final file = File(savePath);

    try {
      await file.parent.create(
        recursive: true,
      );

      // Existing file
      if (await file.exists() && !overwrite) {
        onStart?.call(id);

        onStatus?.call(
          DownloadStatus.completed,
        );

        onComplete?.call(file);

        return file;
      }

      final cancelToken = CancelToken();

      _cancelTokens[id] = cancelToken;

      onStart?.call(id);

      int attempt = 0;

      while (attempt <= retryCount) {
        final startTime = DateTime.now();

        try {
          onStatus?.call(
            DownloadStatus.downloading,
          );

          await _dio.download(
            url,
            savePath,
            cancelToken: cancelToken,
            options: Options(
              headers: headers,
            ),
            deleteOnError: true,
            onReceiveProgress: (
              received,
              total,
            ) {
              if (total <= 0) {
                return;
              }

              final elapsed = DateTime.now().difference(startTime);

              final seconds = elapsed.inMilliseconds / 1000;

              double speed = 0;

              if (seconds > 0) {
                speed = received / seconds;
              }

              final progress = DownloadProgress(
                received: received,
                total: total,
                progress: received / total,
                speed: speed,
                elapsed: elapsed,
              );

              onProgress?.call(progress);
            },
          );

          final completedFile = File(savePath);

          onStatus?.call(
            DownloadStatus.completed,
          );

          onComplete?.call(
            completedFile,
          );

          return completedFile;
        } on DioException catch (e) {
          // Cancelled
          if (CancelToken.isCancel(e)) {
            final exception = DownloadException(
              type: DownloadErrorType.cancelled,
              message: 'Download cancelled',
            );

            onStatus?.call(
              DownloadStatus.cancelled,
            );

            onError?.call(exception);

            throw exception;
          }

          attempt++;

          if (attempt > retryCount) {
            final exception = _createDownloadException(e);

            onStatus?.call(
              DownloadStatus.failed,
            );

            onError?.call(exception);

            throw exception;
          }

          // Retry
          onStatus?.call(
            DownloadStatus.retrying,
          );

          await Future.delayed(
            retryDelay * attempt,
          );
        } catch (e) {
          final exception = DownloadException(
            type: DownloadErrorType.unknown,
            message: e.toString(),
          );

          onStatus?.call(
            DownloadStatus.failed,
          );

          onError?.call(exception);

          throw exception;
        }
      }

      throw const DownloadException(
        type: DownloadErrorType.unknown,
        message: 'Download failed',
      );
    } finally {
      _cancelTokens.remove(id);
    }
  }

  /// Cancel a specific download.
  static void cancel(
    String downloadId,
  ) {
    final token = _cancelTokens[downloadId];

    if (token != null && !token.isCancelled) {
      token.cancel(
        'Download cancelled',
      );
    }
  }

  /// Cancel all active downloads.
  static void cancelAll() {
    for (final token in _cancelTokens.values) {
      if (!token.isCancelled) {
        token.cancel(
          'All downloads cancelled',
        );
      }
    }
  }

  static DownloadException _createDownloadException(
    DioException exception,
  ) {
    if (exception.type == DioExceptionType.connectionTimeout) {
      return const DownloadException(
        type: DownloadErrorType.timeout,
        message: 'Connection timeout',
      );
    }

    if (exception.type == DioExceptionType.receiveTimeout) {
      return const DownloadException(
        type: DownloadErrorType.timeout,
        message: 'Download timeout',
      );
    }

    if (exception.type == DioExceptionType.sendTimeout) {
      return const DownloadException(
        type: DownloadErrorType.timeout,
        message: 'Request timeout',
      );
    }

    if (exception.response != null) {
      return DownloadException(
        type: DownloadErrorType.server,
        message: 'Server returned an error',
        statusCode: exception.response?.statusCode,
      );
    }

    if (exception.error is SocketException) {
      return const DownloadException(
        type: DownloadErrorType.network,
        message: 'Network connection failed',
      );
    }

    return DownloadException(
      type: DownloadErrorType.network,
      message: exception.message ?? 'Download failed',
      statusCode: exception.response?.statusCode,
    );
  }

  static String _generateDownloadId() {
    return DateTime.now().microsecondsSinceEpoch.toString();
  }
}
