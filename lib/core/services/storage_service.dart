import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/enums/report_language.dart';
import '../config/ai_config.dart';
import '../constants/app_constants.dart';
import '../utils/logger.dart';

/// Centralized local persistence wrapper for non-sensitive preferences and
/// encrypted key-value storage.
class StorageService extends GetxService {
  StorageService({
    FlutterSecureStorage? secureStorage,
    String? bundledApiKey,
  }) : _secureStorage =
           secureStorage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(),
           ),
       _bundledApiKey = bundledApiKey;

  final FlutterSecureStorage _secureStorage;
  final String? _bundledApiKey;
  SharedPreferences? _preferences;
  String? _cachedGeminiApiKey;

  Future<StorageService> init() async {
    _preferences = await SharedPreferences.getInstance();
    await syncAndLoadGeminiApiKey();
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
}
