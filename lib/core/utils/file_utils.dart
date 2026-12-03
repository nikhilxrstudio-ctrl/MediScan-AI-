import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../constants/app_constants.dart';

/// File metadata and MIME utilities for medical documents and images.
abstract final class FileUtils {
  static const Map<String, String> _mimeTypes = <String, String>{
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'heic': 'image/heic',
    'pdf': 'application/pdf',
  };

  /// Extracts a lowercase file extension without the leading dot.
  static String extractExtension(String fileNameOrPath) {
    final trimmed = fileNameOrPath.trim();
    final dotIndex = trimmed.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == trimmed.length - 1) {
      return '';
    }
    return trimmed.substring(dotIndex + 1).toLowerCase();
  }

  /// Extracts the file name from a full file path.
  static String extractFileName(String filePath) {
    final normalized = filePath.replaceAll('\\', '/');
    final slashIndex = normalized.lastIndexOf('/');
    if (slashIndex == -1 || slashIndex == normalized.length - 1) {
      return normalized;
    }
    return normalized.substring(slashIndex + 1);
  }

  /// Maps a file name or path to its standard MIME type, defaulting safely.
  static String resolveMimeType(String fileNameOrPath) {
    final ext = extractExtension(fileNameOrPath);
    return _mimeTypes[ext] ?? 'application/octet-stream';
  }

  static bool isSupportedExtension(String fileNameOrPath) {
    final ext = extractExtension(fileNameOrPath);
    return AppConstants.supportedUploadExtensions.contains(ext);
  }

  static bool isImageFile(String fileNameOrPath) {
    final ext = extractExtension(fileNameOrPath);
    return AppConstants.supportedImageExtensions.contains(ext);
  }

  static bool isPdfFile(String fileNameOrPath) {
    return extractExtension(fileNameOrPath) == 'pdf';
  }

  /// Formats a byte count into a human-readable string (e.g. `2.4 MB`).
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  /// Safely reads file size in bytes without throwing on missing files.
  static Future<int> safeFileSize(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      return 0;
    }
    return file.length();
  }

  /// Computes a streaming SHA-256 hex digest for duplicate document detection.
  static Future<String> computeSha256(String path) async {
    final file = File(path);
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  /// Computes a deterministic SHA-256 digest across an unordered set of files
  /// (used for multi-side medicine package duplicate checks).
  static Future<String> computeMultiFileSha256(List<String> paths) async {
    final hashes = <String>[];
    for (final path in paths) {
      hashes.add(await computeSha256(path));
    }
    hashes.sort();
    return sha256.convert(utf8.encode(hashes.join(':'))).toString();
  }
}
