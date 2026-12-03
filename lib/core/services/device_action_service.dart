import 'package:flutter/services.dart';

import '../utils/checkup_date_utils.dart';
import '../utils/logger.dart';

/// Metadata describing the currently running application binary.
class InstalledAppInfo {
  const InstalledAppInfo({
    required this.versionName,
    required this.buildNumber,
  });

  final String versionName;
  final int buildNumber;

  String get displayLabel => 'v$versionName ($buildNumber)';
}

/// Outcome of launching the Android package installer for a downloaded APK.
enum ApkInstallResult {
  launched,
  permissionRequired,
  failed,
  unsupported,
}

/// Launches device-native actions (calendar, phone dialer, external URLs,
/// installed version lookup, and Android APK installation) via platform channels.
class DeviceActionService {
  DeviceActionService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.example.mediscan_ai/device_actions';

  final MethodChannel _channel;

  /// Opens the phone's available calendar app with a pre-filled checkup reminder.
  Future<bool> openCalendarReminder({
    required DateTime checkupDate,
    required String title,
    String description = '',
    String location = '',
  }) async {
    // Schedule a 30-minute slot starting at 9:00 AM when only a calendar date was found.
    final hasExplicitTime = checkupDate.hour != 0 || checkupDate.minute != 0;
    final startTime = hasExplicitTime
        ? checkupDate
        : DateTime(checkupDate.year, checkupDate.month, checkupDate.day, 9, 0);
    final endTime = startTime.add(const Duration(minutes: 30));

    try {
      final launched = await _channel.invokeMethod<bool>(
        'openCalendarReminder',
        <String, dynamic>{
          'startTimeMs': startTime.millisecondsSinceEpoch,
          'endTimeMs': endTime.millisecondsSinceEpoch,
          'title': title,
          'description': description,
          'location': location,
        },
      );
      return launched ?? false;
    } on MissingPluginException {
      return false;
    } catch (error) {
      AppLogger.error(
        'Failed to open calendar reminder',
        tag: 'DeviceAction',
        error: error,
      );
      return false;
    }
  }

  /// Opens the device phone dialer pre-filled with [rawPhoneNumber].
  Future<bool> dialPhoneNumber(String rawPhoneNumber) async {
    final sanitized = CheckupDateUtils.sanitizePhoneNumber(rawPhoneNumber);
    if (sanitized.isEmpty) {
      return false;
    }

    try {
      final launched = await _channel.invokeMethod<bool>(
        'dialPhoneNumber',
        <String, dynamic>{'phoneNumber': sanitized},
      );
      return launched ?? false;
    } on MissingPluginException {
      return false;
    } catch (error) {
      AppLogger.error(
        'Failed to open dialer for $sanitized',
        tag: 'DeviceAction',
        error: error,
      );
      return false;
    }
  }

  /// Opens an external HTTP(S) URL in the device's default browser.
  Future<bool> openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }

    try {
      final launched = await _channel.invokeMethod<bool>(
        'openExternalUrl',
        <String, dynamic>{'url': uri.toString()},
      );
      return launched ?? false;
    } on MissingPluginException {
      return false;
    } catch (error) {
      AppLogger.error(
        'Failed to open external URL',
        tag: 'DeviceAction',
        error: error,
      );
      return false;
    }
  }

  /// Reads the installed binary's version name and build number from native OS.
  Future<InstalledAppInfo?> getAppInfo() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getAppInfo');
      if (raw == null) return null;
      final versionName = (raw['versionName'] as String?)?.trim() ?? '';
      final rawBuild = raw['buildNumber'];
      final buildNumber = rawBuild is int
          ? rawBuild
          : int.tryParse(rawBuild?.toString() ?? '') ?? 0;
      if (versionName.isEmpty || buildNumber <= 0) {
        return null;
      }
      return InstalledAppInfo(
        versionName: versionName,
        buildNumber: buildNumber,
      );
    } on MissingPluginException {
      return null;
    } catch (error) {
      AppLogger.warning(
        'Unable to read native app version info: $error',
        tag: 'DeviceAction',
      );
      return null;
    }
  }

  /// Returns the app-private cache directory mapped to FileProvider for updates.
  Future<String?> getUpdatesDirectory() async {
    try {
      final path = await _channel.invokeMethod<String>('getUpdatesDirectory');
      final trimmed = path?.trim() ?? '';
      return trimmed.isEmpty ? null : trimmed;
    } on MissingPluginException {
      return null;
    } catch (error) {
      AppLogger.warning(
        'Unable to resolve updates cache directory: $error',
        tag: 'DeviceAction',
      );
      return null;
    }
  }

  /// Prompts the Android OS installer for the downloaded APK at [filePath].
  Future<ApkInstallResult> installApk(String filePath) async {
    final trimmed = filePath.trim();
    if (trimmed.isEmpty) {
      return ApkInstallResult.failed;
    }

    try {
      final code = await _channel.invokeMethod<String>(
        'installApk',
        <String, dynamic>{'filePath': trimmed},
      );
      return switch (code) {
        'LAUNCHED' => ApkInstallResult.launched,
        'PERMISSION_REQUIRED' => ApkInstallResult.permissionRequired,
        'UNSUPPORTED' => ApkInstallResult.unsupported,
        _ => ApkInstallResult.failed,
      };
    } on MissingPluginException {
      return ApkInstallResult.unsupported;
    } catch (error) {
      AppLogger.error(
        'Failed to invoke APK installer',
        tag: 'DeviceAction',
        error: error,
      );
      return ApkInstallResult.failed;
    }
  }
}
