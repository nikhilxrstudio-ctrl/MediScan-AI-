import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../app/routes/app_routes.dart';
import '../../../common/enums/app_status.dart';
import '../../../common/enums/notification_permission_state.dart';
import '../../../common/enums/report_language.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../data/models/medical_report_model.dart';
import '../../../data/repositories/medical_report_repository.dart';

typedef SettingsPermissionStatusReader = Future<PermissionStatus> Function();
typedef SettingsPermissionRequester = Future<PermissionStatus> Function();
typedef SettingsAppOpener = Future<bool> Function();

/// Manages report output language preference, live OS notification permission
/// checks (never persisted locally), and analyzed report history navigation.
class SettingsController extends GetxController
    with ScrollCollapseMixin, WidgetsBindingObserver {
  SettingsController({
    required MedicalReportRepository repository,
    NotificationService? notificationService,
    SettingsPermissionStatusReader? readPermissionStatus,
    SettingsPermissionRequester? requestPermissionStatus,
    SettingsAppOpener? openSettings,
  }) : _repository = repository,
       _notificationService = notificationService,
       _readPermissionStatus = readPermissionStatus,
       _requestPermissionStatus = requestPermissionStatus,
       _openSettings = openSettings;

  final MedicalReportRepository _repository;
  final NotificationService? _notificationService;
  final SettingsPermissionStatusReader? _readPermissionStatus;
  final SettingsPermissionRequester? _requestPermissionStatus;
  final SettingsAppOpener? _openSettings;

  final Rx<ReportLanguage> selectedLanguage = ReportLanguage.english.obs;
  final Rx<NotificationPermissionUiState> notificationState =
      NotificationPermissionUiState.prompt.obs;
  final RxBool isMutedInApp = false.obs;
  final RxBool isUpdatingNotification = false.obs;
  final Rx<AppStatus> reportsStatus = AppStatus.initial.obs;
  final RxList<MedicalReportModel> reports = <MedicalReportModel>[].obs;
  final RxBool hasUserApiKey = false.obs;
  final RxBool hasConfiguredApiKey = false.obs;
  final RxString maskedApiKey = ''.obs;

  Worker? _reportsWorker;
  Worker? _apiKeyWorker;

  bool get isNotificationGranted =>
      notificationState.value == NotificationPermissionUiState.granted &&
      !isMutedInApp.value;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    initScrollCollapse();
    selectedLanguage.value = _repository.getSelectedReportLanguage();
    isMutedInApp.value = _resolveNotificationService()?.isMutedByUser ?? false;
    syncNotificationPermission();
    _syncApiKeyState();
    loadReports();
    _reportsWorker = ever<int>(_repository.reportsVersion, (_) => loadReports());
    _apiKeyWorker = ever<int>(_repository.apiKeyVersion, (_) => _syncApiKeyState());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      syncNotificationPermission();
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    disposeScrollCollapse();
    _reportsWorker?.dispose();
    _apiKeyWorker?.dispose();
    super.onClose();
  }

  void _syncApiKeyState() {
    hasUserApiKey.value = _repository.hasUserGeminiApiKey();
    hasConfiguredApiKey.value = _repository.hasConfiguredGeminiApiKey();
    maskedApiKey.value = _repository.getMaskedUserGeminiApiKey();
  }

  Future<void> saveGeminiApiKey(String apiKey) async {
    await _repository.saveUserGeminiApiKey(apiKey);
    _syncApiKeyState();
  }

  Future<void> clearGeminiApiKey() async {
    await _repository.clearUserGeminiApiKey();
    _syncApiKeyState();
  }

  Future<void> selectLanguage(ReportLanguage language) async {
    selectedLanguage.value = language;
    await _repository.setSelectedReportLanguage(language);
  }

  /// Checks live OS notification permission every time without caching locally.
  Future<void> syncNotificationPermission() async {
    isMutedInApp.value = _resolveNotificationService()?.isMutedByUser ?? false;
    try {
      final status = await (_readPermissionStatus != null
          ? _readPermissionStatus()
          : Permission.notification.status);
      _applyPermissionStatus(status);
      if (status.isGranted || status.isProvisional) {
        await _resolveNotificationService()?.init();
      }
    } on MissingPluginException {
      // Safe no-op in headless tests without platform channels.
    } on PlatformException catch (e) {
      AppLogger.warning(
        'Unable to read notification permission status: ${e.message ?? e.code}',
        tag: 'Settings',
      );
    }
  }

  /// Turns notifications off inside the app when enabled (without redirecting
  /// to device App Info), or opens the allow-notifications sheet when off.
  Future<void> handleNotificationToggle({VoidCallback? onShowAllowSheet}) async {
    if (isUpdatingNotification.value) return;

    await syncNotificationPermission();
    if (isNotificationGranted) {
      isMutedInApp.value = true;
      await _resolveNotificationService()?.setMutedByUser(true);
      return;
    }

    if (onShowAllowSheet != null) {
      onShowAllowSheet();
      return;
    }
    await requestNotificationPermissionFromSheet();
  }

  /// Called when the user taps Allow inside the notification permission sheet.
  /// Requests OS notification permission directly instead of jumping to App Info.
  Future<bool> requestNotificationPermissionFromSheet() async {
    if (isUpdatingNotification.value) return false;

    isUpdatingNotification.value = true;
    try {
      isMutedInApp.value = false;
      await _resolveNotificationService()?.setMutedByUser(false);

      final current = await (_readPermissionStatus != null
          ? _readPermissionStatus()
          : Permission.notification.status);
      if (current.isGranted || current.isProvisional) {
        _applyPermissionStatus(current);
        await _resolveNotificationService()?.init();
        return true;
      }

      final requested = await (_requestPermissionStatus != null
          ? _requestPermissionStatus()
          : Permission.notification.request());
      _applyPermissionStatus(requested);
      if (requested.isGranted || requested.isProvisional) {
        await _resolveNotificationService()?.init();
        return true;
      }
      return false;
    } on MissingPluginException {
      notificationState.value = NotificationPermissionUiState.denied;
      return false;
    } on PlatformException catch (e) {
      AppLogger.warning(
        'Failed to request notification permission: ${e.message ?? e.code}',
        tag: 'Settings',
      );
      return false;
    } finally {
      isUpdatingNotification.value = false;
    }
  }

  Future<void> openNotificationDeviceSettings() async {
    try {
      await (_openSettings != null ? _openSettings() : openAppSettings());
    } on MissingPluginException {
      // Safe no-op in headless tests.
    }
  }

  NotificationService? _resolveNotificationService() {
    if (_notificationService != null) return _notificationService;
    if (Get.isRegistered<NotificationService>()) {
      return Get.find<NotificationService>();
    }
    return null;
  }

  void _applyPermissionStatus(PermissionStatus status) {
    if (status.isGranted || status.isProvisional) {
      notificationState.value = NotificationPermissionUiState.granted;
      return;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      notificationState.value = NotificationPermissionUiState.permanentlyDenied;
      return;
    }
    notificationState.value = NotificationPermissionUiState.denied;
  }

  Future<void> refreshSettings() async {
    await Future.wait<void>(<Future<void>>[
      syncNotificationPermission(),
      loadReports(),
    ]);
  }

  Future<void> loadReports() async {
    reportsStatus.value = AppStatus.loading;
    final items = await _repository.getReportHistory();
    reports.assignAll(items);
    reportsStatus.value = items.isEmpty ? AppStatus.empty : AppStatus.success;
  }

  Future<void> goToHistory() async {
    await Get.toNamed<void>(AppRoutes.history);
    await loadReports();
  }
}
