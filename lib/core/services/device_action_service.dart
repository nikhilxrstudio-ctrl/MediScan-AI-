import 'package:flutter/services.dart';

import '../utils/checkup_date_utils.dart';
import '../utils/logger.dart';

/// Launches device-native actions (any available calendar app or phone dialer)
/// via a platform channel without hardcoding third-party packages.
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
}
