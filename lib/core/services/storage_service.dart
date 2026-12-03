import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/enums/report_language.dart';
import '../../common/enums/upload_scan_mode.dart';
import '../../data/models/daily_usage_quota.dart';
import '../config/ai_config.dart';
import '../constants/app_constants.dart';
import '../utils/logger.dart';

/// Centralized local persistence wrapper for non-sensitive preferences and
/// encrypted key-value storage.
class StorageService extends GetxService {
  StorageService({
    FlutterSecureStorage? secureStorage,
    String? bundledApiKey,
    DateTime Function()? nowProvider,
  }) : _secureStorage =
           secureStorage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(),
           ),
       _bundledApiKey = bundledApiKey,
       _nowProvider = nowProvider ?? DateTime.now;

  final FlutterSecureStorage _secureStorage;
  final String? _bundledApiKey;
  final DateTime Function() _nowProvider;
  SharedPreferences? _preferences;
  final RxInt subscriptionVersion = 0.obs;
  String? _cachedGeminiApiKey;
  String? _quotaReportDateKey;
  int _quotaReportCount = 0;
  String? _quotaMedicineDateKey;
  int _quotaMedicineCount = 0;

  Future<StorageService> init() async {
    _preferences = await SharedPreferences.getInstance();
    await syncAndLoadGeminiApiKey();
    await loadDailyUsageQuota();
    AppLogger.info('StorageService initialized', tag: 'Storage');
    return this;
  }

  SharedPreferences get _prefs {
    final prefs = _preferences;
    if (prefs == null) {
      throw StateError('StorageService.init() must be called before use.');
    }
    return prefs;
  }

  Future<bool> writeString(String key, String value) =>
      _prefs.setString(key, value);

  String? readString(String key) => _prefs.getString(key);

  Future<bool> writeStringList(String key, List<String> value) =>
      _prefs.setStringList(key, value);

  List<String> readStringList(String key) =>
      _prefs.getStringList(key) ?? const <String>[];

  Future<bool> removePreference(String key) => _prefs.remove(key);

  Future<void> writeSecure(String key, String value) async {
    await _secureStorage.write(key: key, value: value);
  }

  Future<String?> readSecure(String key) => _secureStorage.read(key: key);

  Future<void> deleteSecure(String key) => _secureStorage.delete(key: key);

  Future<void> clearAll() async {
    await _prefs.clear();
    _cachedGeminiApiKey = null;
    try {
      await _secureStorage.deleteAll();
    } on MissingPluginException {
      // Ignore in headless tests without platform channels.
    } on PlatformException {
      // Ignore platform channel failures.
    }
    await syncAndLoadGeminiApiKey();
    await _persistDailyQuota();
  }

  /// Loads persisted daily scan counters, resetting any category whose stored
  /// local calendar date differs from today.
  Future<DailyUsageQuota> loadDailyUsageQuota() async {
    String? rawJson;
    try {
      rawJson = await _secureStorage.read(
        key: AppConstants.dailyScanQuotaStorageKey,
      );
    } on MissingPluginException {
      rawJson = _preferences?.getString(AppConstants.dailyScanQuotaStorageKey);
    } on PlatformException {
      rawJson = _preferences?.getString(AppConstants.dailyScanQuotaStorageKey);
    }

    if ((rawJson == null || rawJson.trim().isEmpty) && _preferences != null) {
      rawJson = _preferences!.getString(AppConstants.dailyScanQuotaStorageKey);
    }

    if (rawJson != null && rawJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is Map<String, dynamic>) {
          _quotaReportDateKey = decoded['report_date'] as String?;
          _quotaReportCount =
              (decoded['report_count'] as num?)?.toInt().clamp(0, 999) ?? 0;
          _quotaMedicineDateKey = decoded['medicine_date'] as String?;
          _quotaMedicineCount =
              (decoded['medicine_count'] as num?)?.toInt().clamp(0, 999) ?? 0;
        }
      } on FormatException {
        _resetQuotaMemory();
      }
    }

    if (_refreshQuotaIfNewDay()) {
      await _persistDailyQuota();
    }

    return getDailyUsageQuota();
  }

  /// Returns current daily report & medicine scan counts scaled by active
  /// subscription tier, automatically resetting counters at local midnight.
  DailyUsageQuota getDailyUsageQuota() {
    final now = _nowProvider().toLocal();
    if (_refreshQuotaIfNewDay(now)) {
      _persistDailyQuota();
    }
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    return DailyUsageQuota.forPlan(
      reportUsed: _quotaReportCount,
      medicineUsed: _quotaMedicineCount,
      nextResetAt: nextMidnight,
      activePlanId: getProSubscriptionPlanId(),
    );
  }

  /// Records one completed non-duplicate AI scan for [mode] on today's date.
  Future<DailyUsageQuota> incrementDailyScanCount(UploadScanMode mode) async {
    final now = _nowProvider().toLocal();
    _refreshQuotaIfNewDay(now);

    switch (mode) {
      case UploadScanMode.report:
        _quotaReportCount++;
      case UploadScanMode.medicine:
        _quotaMedicineCount++;
    }

    await _persistDailyQuota();
    return getDailyUsageQuota();
  }

  bool _refreshQuotaIfNewDay([DateTime? referenceNow]) {
    final now = (referenceNow ?? _nowProvider()).toLocal();
    final todayKey = _formatDateKey(now);
    var changed = false;

    if (_quotaReportDateKey != todayKey) {
      _quotaReportDateKey = todayKey;
      _quotaReportCount = 0;
      changed = true;
    }

    if (_quotaMedicineDateKey != todayKey) {
      _quotaMedicineDateKey = todayKey;
      _quotaMedicineCount = 0;
      changed = true;
    }

    return changed;
  }

  void _resetQuotaMemory() {
    _quotaReportDateKey = null;
    _quotaReportCount = 0;
    _quotaMedicineDateKey = null;
    _quotaMedicineCount = 0;
  }

  String _formatDateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  Future<void> _persistDailyQuota() async {
    final payload = jsonEncode(<String, Object?>{
      'report_date': _quotaReportDateKey,
      'report_count': _quotaReportCount,
      'medicine_date': _quotaMedicineDateKey,
      'medicine_count': _quotaMedicineCount,
    });

    try {
      await _secureStorage.write(
        key: AppConstants.dailyScanQuotaStorageKey,
        value: payload,
      );
    } on MissingPluginException {
      // Ignore in headless tests without secure storage channel.
    } on PlatformException {
      // Ignore platform channel failures.
    }

    await _preferences?.setString(AppConstants.dailyScanQuotaStorageKey, payload);
  }

  /// Ensures the app's configured Gemini API key is persisted encrypted inside
  /// [FlutterSecureStorage] and cached in memory for runtime requests.
  Future<String> syncAndLoadGeminiApiKey() async {
    final compiledKey = (_bundledApiKey ?? AiConfig.apiKey).trim();
    String? existing;

    try {
      existing = await _secureStorage.read(
        key: AppConstants.geminiApiKeySecureKey,
      );
      if (compiledKey.isNotEmpty) {
        if (existing?.trim() != compiledKey) {
          await _secureStorage.write(
            key: AppConstants.geminiApiKeySecureKey,
            value: compiledKey,
          );
        }
        _cachedGeminiApiKey = compiledKey;
      } else {
        _cachedGeminiApiKey = existing?.trim();
      }
    } on MissingPluginException {
      _cachedGeminiApiKey = compiledKey.isNotEmpty ? compiledKey : null;
    } on PlatformException {
      _cachedGeminiApiKey = compiledKey.isNotEmpty ? compiledKey : null;
    }

    return _cachedGeminiApiKey ?? '';
  }

  String getGeminiApiKey() => _cachedGeminiApiKey?.trim() ?? '';

  bool hasGeminiApiKey() => getGeminiApiKey().isNotEmpty;

  ReportLanguage getReportLanguage() {
    final code = _prefs.getString(AppConstants.reportLanguageKey);
    return ReportLanguage.fromCode(code);
  }

  Future<bool> setReportLanguage(ReportLanguage language) {
    return _prefs.setString(AppConstants.reportLanguageKey, language.code);
  }

  bool hasCompletedOnboarding() {
    return _prefs.getBool(AppConstants.onboardingCompletedKey) ?? false;
  }

  Future<bool> setOnboardingCompleted(bool completed) {
    return _prefs.setBool(AppConstants.onboardingCompletedKey, completed);
  }

  /// App-side user preference for receiving MediScan notifications (OS
  /// runtime permission itself is always checked live and never cached here).
  bool isAppNotificationsEnabled() {
    return _prefs.getBool(AppConstants.appNotificationsEnabledKey) ?? true;
  }

  Future<bool> setAppNotificationsEnabled(bool enabled) {
    return _prefs.setBool(AppConstants.appNotificationsEnabledKey, enabled);
  }

  String getProSubscriptionPlanId() {
    final prefs = _preferences;
    if (prefs == null) return '';
    final planId =
        (prefs.getString(AppConstants.proSubscriptionPlanKey) ?? '').trim();
    if (planId.isEmpty) return '';
    final expiresAt = getProSubscriptionExpiresAt();
    if (expiresAt != null && !expiresAt.isAfter(_nowProvider())) {
      return '';
    }
    return planId;
  }

  Future<bool> setProSubscriptionPlanId(
    String? planId, {
    bool notify = true,
  }) async {
    final normalized = planId?.trim() ?? '';
    final ok = normalized.isEmpty
        ? await _prefs.remove(AppConstants.proSubscriptionPlanKey)
        : await _prefs.setString(AppConstants.proSubscriptionPlanKey, normalized);
    if (notify) {
      subscriptionVersion.value++;
    }
    return ok;
  }

  bool isProActive() => getProSubscriptionPlanId().isNotEmpty;

  String getProSubscriptionId() {
    return (_prefs.getString(AppConstants.proSubscriptionIdKey) ?? '').trim();
  }

  String getProCustomerEmail() {
    return (_prefs.getString(AppConstants.proCustomerEmailKey) ?? '').trim();
  }

  String getProCustomerName() {
    return (_prefs.getString(AppConstants.proCustomerNameKey) ?? '').trim();
  }

  DateTime? getProSubscriptionStartedAt() {
    final ms = _prefs.getInt(AppConstants.proStartedAtMsKey);
    if (ms == null || ms <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  DateTime? getProSubscriptionExpiresAt() {
    final ms = _preferences?.getInt(AppConstants.proExpiresAtMsKey);
    if (ms == null || ms <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> saveStripeSubscriptionDetails({
    required String planId,
    String? subscriptionId,
    String? customerEmail,
    String? customerName,
    DateTime? startedAt,
    DateTime? expiresAt,
  }) async {
    await setProSubscriptionPlanId(planId, notify: false);
    final normalizedSubId = subscriptionId?.trim() ?? '';
    if (normalizedSubId.isNotEmpty) {
      await _prefs.setString(AppConstants.proSubscriptionIdKey, normalizedSubId);
    }
    final normalizedEmail = customerEmail?.trim() ?? '';
    if (normalizedEmail.isNotEmpty) {
      await _prefs.setString(AppConstants.proCustomerEmailKey, normalizedEmail);
    }
    final normalizedName = customerName?.trim() ?? '';
    if (normalizedName.isNotEmpty) {
      await _prefs.setString(AppConstants.proCustomerNameKey, normalizedName);
    }
    if (startedAt != null) {
      await _prefs.setInt(
        AppConstants.proStartedAtMsKey,
        startedAt.millisecondsSinceEpoch,
      );
    }
    if (expiresAt != null) {
      await _prefs.setInt(
        AppConstants.proExpiresAtMsKey,
        expiresAt.millisecondsSinceEpoch,
      );
    }
    subscriptionVersion.value++;
  }

  Future<void> clearProSubscription() async {
    await Future.wait<bool>(<Future<bool>>[
      _prefs.remove(AppConstants.proSubscriptionPlanKey),
      _prefs.remove(AppConstants.proSubscriptionIdKey),
      _prefs.remove(AppConstants.proStartedAtMsKey),
      _prefs.remove(AppConstants.proExpiresAtMsKey),
    ]);
    subscriptionVersion.value++;
  }
}
