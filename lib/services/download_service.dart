import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';

import '../models/track.dart';

class StorageBreakdown {
  const StorageBreakdown({
    required this.downloadsBytes,
    required this.cacheBytes,
    required this.downloadCount,
  });

  final int downloadsBytes;
  final int cacheBytes;
  final int downloadCount;

  int get totalBytes => downloadsBytes + cacheBytes;
}

class DownloadService {
  DownloadService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(minutes: 5),
                followRedirects: true,
                maxRedirects: 8,
              ),
            );

  final Dio _dio;
  final Map<String, CancelToken> _activeTokens = {};

  Future<Directory?> _downloadsDir() async {
    if (kIsWeb) return null;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/cutietest_downloads');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  String _safeFileName(Track track) {
    final safeId = track.id.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    return '$safeId.${track.preferredFileExtension}';
  }

  Future<Track> downloadTrack(
    Track track, {
    required bool preferLossless,
    required void Function(double progress) onProgress,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Offline file downloads are available on the Android APK & iOS IPA builds.',
      );
    }

    final dir = await _downloadsDir();
    if (dir == null) {
      throw Exception('Offline storage directory unavailable');
    }

    final url = preferLossless ? track.preferredDownloadUrl : track.streamUrl;
    final targetPath = '${dir.path}/${_safeFileName(track)}';
    final tempPath = '$targetPath.part';

    final token = CancelToken();
    _activeTokens[track.id] = token;

    try {
      await _dio.download(
        url,
        tempPath,
        cancelToken: token,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            onProgress((received / total).clamp(0.0, 1.0));
          } else {
            onProgress(0.35);
          }
        },
      );

      final tempFile = File(tempPath);
      if (await File(targetPath).exists()) {
        await File(targetPath).delete();
      }
      final savedFile = await tempFile.rename(targetPath);
      final size = await savedFile.length();
      onProgress(1.0);

      return track.copyWith(
        localFilePath: savedFile.path,
        fileSizeBytes: size,
        addedAtEpochMs: DateTime.now().millisecondsSinceEpoch,
      );
    } catch (e) {
      final partial = File(tempPath);
      if (await partial.exists()) {
        await partial.delete();
      }
      rethrow;
    } finally {
      _activeTokens.remove(track.id);
    }
  }

  void cancelDownload(String trackId) {
    _activeTokens[trackId]?.cancel('Cancelled by user');
    _activeTokens.remove(trackId);
  }

  Future<void> deleteDownloadedFile(String? localPath) async {
    if (kIsWeb || localPath == null || localPath.isEmpty) return;
    final file = File(localPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<bool> fileExists(String? localPath) async {
    if (kIsWeb || localPath == null || localPath.isEmpty) return false;
    return File(localPath).exists();
  }

  Future<StorageBreakdown> computeStorageUsage() async {
    if (kIsWeb) {
      return const StorageBreakdown(
        downloadsBytes: 0,
        cacheBytes: 0,
        downloadCount: 0,
      );
    }

    int downloadsBytes = 0;
    int downloadCount = 0;
    final dir = await _downloadsDir();
    if (dir != null && await dir.exists()) {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File && !entity.path.endsWith('.part')) {
          downloadsBytes += await entity.length();
          downloadCount++;
        }
      }
    }

    int cacheBytes = 0;
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity
            in tempDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            cacheBytes += await entity.length();
          }
        }
      }
    } catch (_) {}

    return StorageBreakdown(
      downloadsBytes: downloadsBytes,
      cacheBytes: cacheBytes,
      downloadCount: downloadCount,
    );
  }

  Future<void> clearCachePreservingDownloads() async {
    try {
      await DefaultCacheManager().emptyCache();
    } catch (_) {}
    if (kIsWeb) return;
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(followLinks: false)) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    double size = bytes.toDouble();
    int unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
  }
}
