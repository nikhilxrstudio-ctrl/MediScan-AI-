import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/enums/report_language.dart';
import '../constants/app_constants.dart';
import '../utils/logger.dart';

/// Centralized local persistence wrapper for non-sensitive preferences and
/// encrypted key-value storage.
class StorageService extends GetxService {
  StorageService({
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage =
           secureStorage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(),
           );

  final FlutterSecureStorage _secureStorage;
  SharedPreferences? _preferences;
  String? _cachedGeminiApiKey;

  Future<StorageService> init() async {
    _preferences = await SharedPreferences.getInstance();
    await loadUserGeminiApiKey();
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
    await _secureStorage.deleteAll();
  }

  /// Loads any user-supplied Gemini API key from encrypted storage into memory.
  Future<String> loadUserGeminiApiKey() async {
    try {
      final stored = await _secureStorage.read(
        key: AppConstants.geminiApiKeySecureKey,
      );
      _cachedGeminiApiKey = stored?.trim();
    } on MissingPluginException {
      _cachedGeminiApiKey = null;
    } on PlatformException {
      _cachedGeminiApiKey = null;
    }
    return _cachedGeminiApiKey ?? '';
  }

  String getUserGeminiApiKey() => _cachedGeminiApiKey?.trim() ?? '';

  bool hasUserGeminiApiKey() => getUserGeminiApiKey().isNotEmpty;

  Future<void> saveUserGeminiApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await clearUserGeminiApiKey();
      return;
    }
    await _secureStorage.write(
      key: AppConstants.geminiApiKeySecureKey,
      value: trimmed,
    );
    _cachedGeminiApiKey = trimmed;
  }

  Future<void> clearUserGeminiApiKey() async {
    _cachedGeminiApiKey = null;
    await _secureStorage.delete(key: AppConstants.geminiApiKeySecureKey);
  }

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
}
