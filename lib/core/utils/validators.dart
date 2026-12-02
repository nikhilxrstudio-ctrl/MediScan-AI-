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

  /// Validates required text input fields.
  static String? requiredField(String? value, {String fieldName = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }
}
