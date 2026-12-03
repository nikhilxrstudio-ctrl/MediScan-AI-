import 'dart:io';

import '../constants/app_constants.dart';
import 'file_utils.dart';

/// Input and file validation helpers shared across controllers and widgets.
abstract final class Validators {
  /// Validates that a selected medical document exists, has a supported format,
  /// is non-empty, and stays within [AppConstants.maxUploadFileSizeBytes].
  ///
  /// Returns `null` if valid, or a user-friendly error message otherwise.
  static Future<String?> validateMedicalFile(String? filePath) async {
    if (filePath == null || filePath.trim().isEmpty) {
      return 'Please select a medical document or image first.';
    }

    final file = File(filePath);
    if (!await file.exists()) {
      return 'The selected file could not be found on this device.';
    }

    if (!FileUtils.isSupportedExtension(filePath)) {
      final supported = AppConstants.supportedUploadExtensions
          .map((ext) => ext.toUpperCase())
          .join(', ');
      return 'Unsupported file format. Supported formats: $supported.';
    }

    final sizeBytes = await file.length();
    if (sizeBytes <= 0) {
      return 'The selected file appears to be empty or unreadable.';
    }

    if (sizeBytes > AppConstants.maxUploadFileSizeBytes) {
      final maxSize = FileUtils.formatFileSize(
        AppConstants.maxUploadFileSizeBytes,
      );
      return 'File exceeds the maximum allowed size of $maxSize.';
    }

    return null;
  }

  /// Validates that at least [AppConstants.minMedicineSideImages] side photos
  /// are selected for a multi-side medicine package scan.
  static Future<String?> validateMedicineSideImages(
    List<String> filePaths,
  ) async {
    final cleaned = filePaths
        .map((path) => path.trim())
        .where((path) => path.isNotEmpty)
        .toList(growable: false);

    if (cleaned.length < AppConstants.minMedicineSideImages) {
      return 'Please upload at least ${AppConstants.minMedicineSideImages} side photos (for example, front & back) of the medicine.';
    }

    if (cleaned.length > AppConstants.maxMedicineSideImages) {
      return 'You can upload up to ${AppConstants.maxMedicineSideImages} side photos at once.';
    }

    var totalBytes = 0;
    for (var i = 0; i < cleaned.length; i++) {
      final path = cleaned[i];
      final sideLabel = 'Side ${i + 1}';

      final file = File(path);
      if (!await file.exists()) {
        return '$sideLabel photo could not be found on this device.';
      }

      if (!FileUtils.isImageFile(path)) {
        final supported = AppConstants.supportedImageExtensions
            .map((ext) => ext.toUpperCase())
            .join(', ');
        return '$sideLabel must be an image file ($supported).';
      }

      final sizeBytes = await file.length();
      if (sizeBytes <= 0) {
        return '$sideLabel photo appears to be empty or unreadable.';
      }

      if (sizeBytes > AppConstants.maxUploadFileSizeBytes) {
        final maxSize = FileUtils.formatFileSize(
          AppConstants.maxUploadFileSizeBytes,
        );
        return '$sideLabel photo exceeds the maximum allowed size of $maxSize.';
      }

      totalBytes += sizeBytes;
    }

    if (totalBytes > AppConstants.maxMedicineTotalSizeBytes) {
      final maxTotal = FileUtils.formatFileSize(
        AppConstants.maxMedicineTotalSizeBytes,
      );
      return 'Combined medicine photos exceed the maximum total size of $maxTotal.';
    }

    return null;
  }

  /// Validates required text input fields.
  static String? requiredField(String? value, {String fieldName = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }
}
