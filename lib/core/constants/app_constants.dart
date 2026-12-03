import 'package:flutter/material.dart';

/// Application-wide static constants.
abstract final class AppConstants {
  static const String appName = 'MediVault AI';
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

  /// Daily scan quotas by plan tier (auto-refresh each local day at 12:00 AM).
  static const int dailyReportScanLimit = 3;
  static const int dailyMedicineScanLimit = 5;
  static const int plusDailyReportScanLimit = 15;
  static const int plusDailyMedicineScanLimit = 25;
  static const int premiumUnlimitedQuotaValue = 999999;

  /// Hosted app release manifest & fallback raw manifest for in-app updates.
  static const String versionManifestUrl =
      'https://nikhilxrstudio-ctrl.github.io/MediScan-AI-/version.json';
  static const String fallbackVersionManifestUrl =
      'https://raw.githubusercontent.com/nikhilxrstudio-ctrl/MediScan-AI-/main/docs/version.json';
  static const String fallbackWebsiteDownloadUrl =
      'https://nikhilxrstudio-ctrl.github.io/MediScan-AI-/#download';
  static const String defaultVersionName = '1.0.9';
  static const int defaultBuildNumber = 10;

  /// Preference keys.
  static const String reportLanguageKey = 'mediscan_report_language';
  static const String onboardingCompletedKey = 'mediscan_onboarding_completed';
  static const String appNotificationsEnabledKey =
      'mediscan_app_notifications_enabled';
  static const String geminiApiKeySecureKey = 'mediscan_gemini_api_key_secure';
  static const String dailyScanQuotaStorageKey = 'medivault_daily_scan_quota_v1';
  static const String proSubscriptionPlanKey = 'medivault_pro_subscription_plan';
  static const String proSubscriptionIdKey = 'medivault_pro_subscription_id';
  static const String proCustomerEmailKey = 'medivault_pro_customer_email';
  static const String proCustomerNameKey = 'medivault_pro_customer_name';
  static const String proStartedAtMsKey = 'medivault_pro_started_at_ms';
  static const String proExpiresAtMsKey = 'medivault_pro_expires_at_ms';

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
