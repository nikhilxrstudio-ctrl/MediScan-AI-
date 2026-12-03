import 'package:flutter/material.dart';

/// Application-wide static constants.
abstract final class AppConstants {
  static const String appName = 'MediScan AI';
  static const String appTagline =
      'AI-powered prescription and medical report analyzer';

  /// Standard design canvas used by ScreenUtil (logical pixels).
  static const Size designSize = Size(375, 812);

  /// Supported file extensions for medical report and prescription uploads.
  static const List<String> supportedImageExtensions = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
  ];

  static const List<String> supportedDocumentExtensions = <String>[
    'pdf',
  ];

  static const List<String> supportedUploadExtensions = <String>[
    ...supportedImageExtensions,
    ...supportedDocumentExtensions,
  ];

  /// Maximum permitted upload size in bytes (15 MB) for inline Gemini payloads.
  static const int maxUploadFileSizeBytes = 15 * 1024 * 1024;

  /// Medicine packaging multi-side upload bounds.
  static const int minMedicineSideImages = 2;
  static const int maxMedicineSideImages = 4;
  static const int maxMedicineTotalSizeBytes = 25 * 1024 * 1024;

  /// Preference keys.
  static const String reportLanguageKey = 'mediscan_report_language';
  static const String onboardingCompletedKey = 'mediscan_onboarding_completed';
  static const String appNotificationsEnabledKey =
      'mediscan_app_notifications_enabled';
  static const String geminiApiKeySecureKey = 'mediscan_user_gemini_api_key';

  /// External URL where users can create a free Google Gemini API key.
  static const String geminiAiStudioUrl = 'https://aistudio.google.com/apikey';

  /// Notification channel identifiers.
  static const String analysisChannelKey = 'mediscan_analysis_channel';
  static const String analysisChannelName = 'Report Analysis Updates';
  static const String analysisChannelDescription =
      'Notifications for completed or failed medical report analyses.';

  static const String reminderChannelKey = 'mediscan_reminder_channel';
  static const String reminderChannelName = 'Follow-Up & Medicine Reminders';
  static const String reminderChannelDescription =
      'Scheduled reminders for future medical reports and consultations.';
}
