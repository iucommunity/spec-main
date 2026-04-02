import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cross_file/cross_file.dart';
import 'package:dio/dio.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:mime/mime.dart';

class MyUpChunk {
  final successfulChunkUploadCodes = const [200, 201, 202, 204, 308];
  final temporaryErrorCodes = const [408, 502, 503, 504];

  final String endPoint;
  final XFile file;
  final Map<String, String> headers;
  final int chunkSize;
  final int attempts;
  final int delayBeforeAttempt;
  final String? connectionCheckEndpoint;

  final void Function()? onOnline;
  final void Function()? onOffline;
  final void Function(int chunkNumber, int chunkSize)? onAttempt;
  final void Function(String message, int chunkNumber, int attemptsLeft)?
      onAttemptFailure;
  final void Function(String message, int chunk, int attempts)? onError;
  final void Function()? onSuccess;
  final void Function(double progress)? onProgress;

  Stream<List<int>> _chunk = Stream.empty();
  int _chunkLength = 0;
  int _fileSize = 0;
  int _chunkCount = 0;
  int _chunkByteSize = 0;
  String? _fileMimeType;
  int _totalChunks = 0;
  int _attemptCount = 0;
  bool _offline = false;
  bool _paused = false;
  bool _stopped = false;

  CancelToken? _currentCancelToken;
  late InternetConnection _internetConnection;
  bool _uploadFailed = false;
  StreamSubscription<InternetStatus>? _connectionStatusSubscription;

  MyUpChunk({
    required this.endPoint,
    required this.file,
    this.headers = const {},
    this.chunkSize = 5120,
    this.attempts = 5,
    this.delayBeforeAttempt = 1,
    this.onOnline,
    this.onOffline,
    this.onAttempt,
    this.onAttemptFailure,
    this.onError,
    this.onSuccess,
    this.onProgress,
    this.connectionCheckEndpoint,
    int? chunkStart,
  }) {
    _validateOptions();
    _chunkByteSize = chunkSize * 1024;
    if (chunkStart != null) _chunkCount = chunkStart;

    var checkEndpoint = connectionCheckEndpoint ?? _endPointUri.origin;
    _internetConnection = InternetConnection.createInstance(
      customCheckOptions: [
        InternetCheckOption(
            uri: Uri.parse('https://www.google.com')), // More reliable endpoint
        InternetCheckOption(uri: Uri.parse(checkEndpoint)),
      ],
      checkInterval: const Duration(seconds: 3), // Adjust check interval
      useDefaultOptions: true, // Include default checks
    );
    _connectionStatusSubscription = _internetConnection.onStatusChange.listen(_connectionChanged);
  }

  Uri get _endPointUri => Uri.parse(endPoint);

  void _validateOptions() {
    if (chunkSize <= 0 || chunkSize % 64 != 0) {
      throw Exception('chunkSize must be a positive number in multiples of 64');
    }
    if (attempts <= 0) {
      throw Exception('retries must be a positive number');
    }
    if (delayBeforeAttempt < 0) {
      throw Exception('delayBeforeAttempt must be a positive number');
    }
  }

  void _connectionChanged(InternetStatus status) {
    final hasConnection = status == InternetStatus.connected;
    if (hasConnection) {
      if (!_offline) return;
      _offline = false;
      if (onOnline != null) onOnline!();
    } else {
      _offline = true;
      if (onOffline != null) onOffline!();
    }
  }

  Future<void> _getMimeType() async {
    try {
      _fileMimeType = lookupMimeType(file.path);
    } catch (_) {
      _fileMimeType = null;
    }
  }

  void pause() => _paused = true;
  void resume() => _paused = false;

  void stop() {
    _stopped = true;
    _uploadFailed = true;
    _currentCancelToken?.cancel(Exception('Upload cancelled by the user'));
    if (onError != null) {
      onError!(
        'Upload cancelled by the user.',
        _chunkCount,
        _attemptCount,
      );
    }
  }

  void restart() {
    if (!_uploadFailed) {
      throw Exception(
          'Upload hasn\'t yet failed, use restart only after all retries have failed.');
    }

    _chunkCount = 0;
    _chunkByteSize = chunkSize * 1024;
    _attemptCount = 0;
    _currentCancelToken = null;

    _offline = false;
    _paused = false;
    _stopped = false;
    _uploadFailed = false;

    startUpload();
  }

  Future<void> startUpload() async {
    debugPrint('----------- [INIT] Starting upload...');

    _fileSize = await file.length();
    debugPrint('----------- [INIT] File size: $_fileSize bytes');

    _totalChunks = (_fileSize / _chunkByteSize).ceil();
    debugPrint('----------- [INIT] Chunk size: $_chunkByteSize bytes');
    debugPrint('----------- [INIT] Total chunks to upload: $_totalChunks');

    await _getMimeType();
    debugPrint('----------- [INIT] Detected MIME type: $_fileMimeType');

    if (_chunkCount > _totalChunks) {
      debugPrint(
          '----------- [ERROR] chunkStart ($_chunkCount) > totalChunks ($_totalChunks)');
      throw Exception(
          'chunkStart ($_chunkCount) exceeds totalChunks ($_totalChunks)');
    }

    Dio dio = Dio();

    while (_chunkCount < _totalChunks && !_stopped) {
      if (_paused) {
        debugPrint('----------- [PAUSE] Upload is paused. Waiting...');
        await Future.delayed(Duration(milliseconds: 500));
        continue;
      }
      if (_offline) {
        debugPrint('----------- [OFFLINE] Device is offline. Waiting...');
        await Future.delayed(Duration(milliseconds: 500));
        continue;
      }

      _getChunk();
      _currentCancelToken = CancelToken();
      _attemptCount = 0;

      while (_attemptCount < attempts) {
        if (_paused || _offline || _stopped) {
          debugPrint(
              '----------- [INTERRUPT] Exiting inner attempt loop due to pause, offline, or stop');
          break;
        }

        _attemptCount++;
        debugPrint(
            '----------- [ATTEMPT] Trying chunk $_chunkCount (Attempt $_attemptCount/$attempts)');

        if (onAttempt != null) onAttempt!(_chunkCount, _chunkLength);

        int rangeStart = _chunkCount * _chunkByteSize;
        int rangeEnd = rangeStart + _chunkLength - 1;
        debugPrint('----------- [CHUNK] Range: $rangeStart - $rangeEnd');

        Map<String, dynamic> putHeaders = {
          'content-range': 'bytes $rangeStart-$rangeEnd/$_fileSize',
          Headers.contentLengthHeader: _chunkLength
        };

        if (_fileMimeType != null) {
          putHeaders[Headers.contentTypeHeader] = _fileMimeType!;
        }

        headers.forEach((key, value) {
          putHeaders.putIfAbsent(key, () => value);
        });

        try {
          debugPrint(
              '----------- [UPLOAD] Sending PUT request for chunk $_chunkCount...');
          final response = await dio.putUri(
            _endPointUri,
            data: _chunk,
            options: Options(
              headers: putHeaders,
              followRedirects: false,
              validateStatus: (_) => true,
            ),
            cancelToken: _currentCancelToken,
            onSendProgress: (sent, total) {
              int sentBytes = (_chunkCount * _chunkByteSize) + sent;
              double progress = (sentBytes * 100.0) / _fileSize;
              if (onProgress != null && progress < 100.0) {
                onProgress!(progress);
                debugPrint(
                    '----------- [PROGRESS] Uploaded: ${progress.toStringAsFixed(2)}%');
              }
            },
          );

          debugPrint('----------- [RESPONSE] Status Code: ${response.statusCode}');

          if (successfulChunkUploadCodes.contains(response.statusCode)) {
            _chunkCount++;
            debugPrint(
                '----------- [SUCCESS] Chunk $_chunkCount uploaded successfully');

            if (onProgress != null) {
              double finalProgress =
                  (_chunkCount * _chunkByteSize * 100.0) / _fileSize;
              if (_chunkCount == _totalChunks) finalProgress = 100.0;
              onProgress!(finalProgress);
              debugPrint(
                  '----------- [PROGRESS] Updated: ${finalProgress.toStringAsFixed(2)}%');
            }

            break; // exit retry loop
          } else if (temporaryErrorCodes.contains(response.statusCode)) {
            debugPrint(
                '----------- [RETRY] Temporary failure (code ${response.statusCode})');
            if (onAttemptFailure != null) {
              onAttemptFailure!(
                'Temporary server error. Retrying...',
                _chunkCount,
                attempts - _attemptCount,
              );
            }
            await Future.delayed(Duration(seconds: delayBeforeAttempt));
          } else {
            debugPrint(
                '----------- [FAIL] Permanent failure (code ${response.statusCode}). Aborting upload.');
            _uploadFailed = true;
            if (onError != null) {
              onError!(
                'Upload failed with status code ${response.statusCode}.',
                _chunkCount,
                _attemptCount,
              );
            }
            return;
          }
        } catch (e) {
          debugPrint('----------- [EXCEPTION] ${e.toString()}');
          if (_attemptCount >= attempts) {
            debugPrint('----------- [FAIL] Max attempts reached. Upload failed.');
            _uploadFailed = true;
            if (onError != null) {
              onError!(
                'Error during upload: ${e.toString()}',
                _chunkCount,
                _attemptCount,
              );
            }
            return;
          } else {
            debugPrint('----------- [RETRY] Retrying after exception...');
            if (onAttemptFailure != null) {
              onAttemptFailure!(
                'Exception during upload. Retrying...',
                _chunkCount,
                attempts - _attemptCount,
              );
            }
            await Future.delayed(Duration(seconds: delayBeforeAttempt));
          }
        }
      }
    }

    if (_chunkCount == _totalChunks && !_uploadFailed && !_stopped) {
      debugPrint('----------- [DONE] All chunks uploaded.');
      if (onSuccess != null) onSuccess!();
    } else {
      debugPrint('----------- [INCOMPLETE] Upload stopped or failed.');
    }
  }

  void _getChunk() {
    final length = _chunkByteSize;
    final start = _chunkCount * length;
    _chunk = file.openRead(start, start + length);
    _chunkLength = (start + length <= _fileSize) ? length : _fileSize - start;
    debugPrint(
        '----------- Prepared chunk $_chunkCount from byte $start to ${start + _chunkLength}');
  }

  /// Cleanup resources when upload is complete or cancelled
  void dispose() {
    _connectionStatusSubscription?.cancel();
    _currentCancelToken?.cancel();
  }
}
