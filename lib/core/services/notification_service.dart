import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_constants.dart';
import '../utils/logger.dart';

/// Handles Awesome Notifications setup, on-demand permission checks, and
/// reusable notification triggers for analysis results and report reminders.
class NotificationService extends GetxService {
  NotificationService({
    AwesomeNotifications? notifications,
  }) : _notifications = notifications ?? AwesomeNotifications();

  final AwesomeNotifications _notifications;
  bool _isInitialized = false;

  static const String _smallIconResource = 'resource://drawable/ic_stat_mediscan';
  static const String _largeIconAsset = 'asset://assets/images/app_logo.png';
  static const Color _brandColor = Color(0xFF8B5CF6);
  static const Color _secondaryColor = Color(0xFFA78BFA);

  /// Initializes notification channels without requesting permissions on startup.
  Future<NotificationService> init() async {
    if (_isInitialized) return this;

    try {
      await _notifications.initialize(
        _smallIconResource,
        <NotificationChannel>[
          NotificationChannel(
            channelKey: AppConstants.analysisChannelKey,
            channelName: AppConstants.analysisChannelName,
            channelDescription: AppConstants.analysisChannelDescription,
            icon: _smallIconResource,
            defaultColor: _brandColor,
            ledColor: _brandColor,
            importance: NotificationImportance.High,
            channelShowBadge: true,
          ),
          NotificationChannel(
            channelKey: AppConstants.reminderChannelKey,
            channelName: AppConstants.reminderChannelName,
            channelDescription: AppConstants.reminderChannelDescription,
            icon: _smallIconResource,
            defaultColor: _secondaryColor,
            ledColor: _secondaryColor,
            importance: NotificationImportance.Default,
            channelShowBadge: true,
          ),
        ],
        debug: kDebugMode,
      );
      _isInitialized = true;
      AppLogger.info('NotificationService initialized', tag: 'Notifications');
    } catch (e) {
      AppLogger.error(
        'Failed to initialize NotificationService',
        tag: 'Notifications',
        error: e,
      );
    }

    return this;
  }

  /// Checks notification permission and requests it only when invoked on demand.
  Future<bool> ensurePermission() async {
    if (!_isInitialized) {
      await init();
    }

    final isAllowed = await _notifications.isNotificationAllowed();
    if (isAllowed) return true;

    return _notifications.requestPermissionToSendNotifications();
  }

  Future<void> showAnalysisCompletedNotification({
    required String reportTitle,
    String? reportId,
  }) async {
    final allowed = await _notifications.isNotificationAllowed();
    if (!allowed) return;

    await _notifications.createNotification(
      content: NotificationContent(
        id: _buildNotificationId(),
        channelKey: AppConstants.analysisChannelKey,
        title: 'Medical Report Ready',
        body: '$reportTitle has been analyzed and is ready to review.',
        icon: _smallIconResource,
        largeIcon: _largeIconAsset,
        color: _brandColor,
        payload: reportId != null
            ? <String, String?>{'reportId': reportId}
            : null,
        notificationLayout: NotificationLayout.Default,
      ),
    );
  }

  Future<void> showAnalysisFailedNotification({
    required String reason,
  }) async {
    final allowed = await _notifications.isNotificationAllowed();
    if (!allowed) return;

    await _notifications.createNotification(
      content: NotificationContent(
        id: _buildNotificationId(),
        channelKey: AppConstants.analysisChannelKey,
        title: 'Report Analysis Failed',
        body: reason,
        icon: _smallIconResource,
        largeIcon: _largeIconAsset,
        color: _brandColor,
        notificationLayout: NotificationLayout.Default,
      ),
    );
  }

  Future<void> scheduleReportReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
  }) async {
    final allowed = await ensurePermission();
    if (!allowed) return;

    final timeZone = await _notifications.getLocalTimeZoneIdentifier();
    await _notifications.createNotification(
      content: NotificationContent(
        id: id,
        channelKey: AppConstants.reminderChannelKey,
        title: title,
        body: body,
        icon: _smallIconResource,
        largeIcon: _largeIconAsset,
        color: _secondaryColor,
        notificationLayout: NotificationLayout.Default,
      ),
      schedule: NotificationCalendar.fromDate(
        date: scheduledAt,
        allowWhileIdle: true,
        repeats: false,
      ),
    );
    AppLogger.debug(
      'Scheduled reminder id=$id tz=$timeZone',
      tag: 'Notifications',
    );
  }

  Future<void> cancelReminder(int id) => _notifications.cancel(id);

  int _buildNotificationId() =>
      DateTime.now().millisecondsSinceEpoch.remainder(100000);
}
