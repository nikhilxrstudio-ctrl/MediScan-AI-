import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../app/routes/app_routes.dart';
import '../../../common/enums/app_status.dart';
import '../../../common/enums/notification_permission_state.dart';
import '../../../common/enums/report_language.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/services/device_action_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../data/models/app_update_info.dart';
import '../../../data/models/daily_usage_quota.dart';
import '../../../data/models/medical_report_model.dart';
import '../../../data/repositories/medical_report_repository.dart';
import '../../paywall/controllers/paywall_controller.dart';
import '../views/widgets/app_update_bottom_sheet.dart';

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
    AppUpdateService? appUpdateService,
    StorageService? storageService,
    SettingsPermissionStatusReader? readPermissionStatus,
    SettingsPermissionRequester? requestPermissionStatus,
    SettingsAppOpener? openSettings,
  }) : _repository = repository,
       _notificationService = notificationService,
       _appUpdateService = appUpdateService,
       _storageService = storageService,
       _readPermissionStatus = readPermissionStatus,
       _requestPermissionStatus = requestPermissionStatus,
       _openSettings = openSettings;

  final MedicalReportRepository _repository;
  final NotificationService? _notificationService;
  final AppUpdateService? _appUpdateService;
  final StorageService? _storageService;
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
  final Rx<DailyUsageQuota> dailyQuota = DailyUsageQuota.initial().obs;
  final RxString activeProPlanId = ''.obs;
  final Rxn<DateTime> activeProStartedAt = Rxn<DateTime>();
  final Rxn<DateTime> activeProExpiresAt = Rxn<DateTime>();

  bool get isProActive => activeProPlanId.value.isNotEmpty;

  String get activeProPlanLabel =>
      PaywallPlanHelper.formatPlanLabel(activeProPlanId.value);

  String get activeProPriceLabel =>
      PaywallPlanHelper.priceLabelForId(activeProPlanId.value);

  bool get canUpgradeProPlan =>
      PaywallPlanHelper.hasAnyUpgradeAvailable(activeProPlanId.value);

  final RxString installedVersionLabel =
      '${AppConstants.defaultVersionName}(${AppConstants.defaultBuildNumber})'
          .obs;
  final RxBool isCheckingUpdate = false.obs;
  final RxBool hasCheckedUpdate = false.obs;
  final RxBool isUpdateAvailable = false.obs;
  final Rxn<AppUpdateInfo> latestUpdate = Rxn<AppUpdateInfo>();
  final RxnString updateErrorMessage = RxnString();
  final Rx<AppUpdateInstallStage> updateStage =
      AppUpdateInstallStage.ready.obs;
  final RxDouble updateDownloadProgress = 0.0.obs;
  final RxInt updateDownloadedBytes = 0.obs;
  final RxInt updateTotalBytes = 0.obs;
  final RxnString updateSheetStatusMessage = RxnString();

  CancelToken? _downloadCancelToken;
  String? _downloadedApkPath;
  Worker? _reportsWorker;
  Worker? _usageWorker;
  Worker? _subscriptionWorker;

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
    syncDailyUsageQuota();
    syncProPlan();
    loadInstalledAppInfo();
    loadReports();
    _reportsWorker = ever<int>(_repository.reportsVersion, (_) => loadReports());
    _usageWorker = ever<int>(
      _repository.usageVersion,
      (_) => syncDailyUsageQuota(),
    );
    final storage = _resolveStorageService();
    if (storage != null) {
      _subscriptionWorker = ever<int>(storage.subscriptionVersion, (_) {
        syncProPlan();
        syncDailyUsageQuota();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      syncNotificationPermission();
      syncDailyUsageQuota();
      syncProPlan();
    }
  }

  @override
  void onClose() {
    _downloadCancelToken?.cancel('Controller closed');
    WidgetsBinding.instance.removeObserver(this);
    disposeScrollCollapse();
    _reportsWorker?.dispose();
    _usageWorker?.dispose();
    _subscriptionWorker?.dispose();
    super.onClose();
  }

  AppUpdateService? _resolveAppUpdateService() {
    if (_appUpdateService != null) return _appUpdateService;
    if (Get.isRegistered<AppUpdateService>()) {
      return Get.find<AppUpdateService>();
    }
    return null;
  }

  Future<void> loadInstalledAppInfo() async {
    final service = _resolveAppUpdateService();
    if (service == null) return;
    final info = await service.getInstalledAppInfo();
    installedVersionLabel.value = info.displayLabel;
  }

  Future<void> checkForUpdates({bool openSheetIfAvailable = true}) async {
    final service = _resolveAppUpdateService();
    if (service == null || isCheckingUpdate.value) return;

    isCheckingUpdate.value = true;
    updateErrorMessage.value = null;

    try {
      final result = await service.checkForUpdates();
      installedVersionLabel.value = result.installed.displayLabel;
      final previousTag = latestUpdate.value?.versionTag;
      latestUpdate.value = result.latest;
      isUpdateAvailable.value = result.isUpdateAvailable;
      hasCheckedUpdate.value = true;

      if (previousTag != result.latest.versionTag) {
        _downloadedApkPath = null;
        updateStage.value = AppUpdateInstallStage.ready;
        updateDownloadProgress.value = 0.0;
        updateDownloadedBytes.value = 0;
        updateTotalBytes.value = result.latest.apkSizeBytes;
        updateSheetStatusMessage.value = null;
      }

      if (result.isUpdateAvailable && openSheetIfAvailable) {
        openUpdatePreviewSheet();
      }
    } catch (error) {
      AppLogger.warning('Update check failed: $error', tag: 'AppUpdate');
      updateErrorMessage.value =
          'Could not check for updates right now. Please verify your internet connection and try again.';
    } finally {
      isCheckingUpdate.value = false;
    }
  }

  void openUpdatePreviewSheet() {
    final update = latestUpdate.value;
    if (update == null) return;

    AppUpdateBottomSheet.show(
      builder: () => Obx(
        () => AppUpdateBottomSheet(
          installedVersionLabel: installedVersionLabel.value,
          update: latestUpdate.value ?? update,
          isUpdateAvailable: isUpdateAvailable.value,
          stage: updateStage.value,
          downloadProgress: updateDownloadProgress.value,
          downloadedBytes: updateDownloadedBytes.value,
          totalBytes: updateTotalBytes.value,
          statusMessage: updateSheetStatusMessage.value,
          onPrimaryAction: startInAppUpdate,
          onCancelDownload: cancelInAppUpdateDownload,
        ),
      ),
    );
  }

  Future<void> startInAppUpdate() async {
    final service = _resolveAppUpdateService();
    final update = latestUpdate.value;
    if (service == null || update == null) return;
    if (updateStage.value == AppUpdateInstallStage.downloading) return;

    updateSheetStatusMessage.value = null;

    final existingPath = _downloadedApkPath;
    if (existingPath != null && File(existingPath).existsSync()) {
      await _launchApkInstaller(service, existingPath);
      return;
    }

    final cancelToken = CancelToken();
    _downloadCancelToken = cancelToken;
    updateStage.value = AppUpdateInstallStage.downloading;
    updateDownloadProgress.value = 0.0;
    updateDownloadedBytes.value = 0;
    updateTotalBytes.value = update.apkSizeBytes;

    try {
      final downloadedPath = await service.downloadUpdate(
        update,
        cancelToken: cancelToken,
        onProgress: (int received, int total) {
          updateDownloadedBytes.value = received;
          updateTotalBytes.value = total;
          if (total > 0) {
            updateDownloadProgress.value = (received / total).clamp(0.0, 1.0);
          }
        },
      );
      _downloadedApkPath = downloadedPath;
      updateStage.value = AppUpdateInstallStage.downloaded;
      updateDownloadProgress.value = 1.0;
      await _launchApkInstaller(service, downloadedPath);
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) {
        updateStage.value = AppUpdateInstallStage.ready;
        updateDownloadProgress.value = 0.0;
        updateDownloadedBytes.value = 0;
        updateSheetStatusMessage.value = 'Download cancelled.';
        return;
      }
      AppLogger.warning('Update download failed: $error', tag: 'AppUpdate');
      updateStage.value = AppUpdateInstallStage.error;
      updateSheetStatusMessage.value =
          'Download failed. Please check your internet connection and tap Retry In-App Update.';
    } catch (error) {
      AppLogger.warning('In-app update failed: $error', tag: 'AppUpdate');
      updateStage.value = AppUpdateInstallStage.error;
      updateSheetStatusMessage.value =
          'Unable to complete in-app update ($error). Please tap Retry In-App Update.';
    } finally {
      if (identical(_downloadCancelToken, cancelToken)) {
        _downloadCancelToken = null;
      }
    }
  }

  Future<void> _launchApkInstaller(
    AppUpdateService service,
    String apkPath,
  ) async {
    final result = await service.installDownloadedApk(apkPath);
    switch (result) {
      case ApkInstallResult.launched:
        updateStage.value = AppUpdateInstallStage.downloaded;
        updateSheetStatusMessage.value =
            'Android installer opened. Follow the prompt to finish updating MediVault AI.';
      case ApkInstallResult.permissionRequired:
        updateStage.value = AppUpdateInstallStage.permissionRequired;
        updateSheetStatusMessage.value =
            'Enable "Allow from this source" for MediVault AI in Settings, then tap Grant & Install Update below.';
      case ApkInstallResult.unsupported:
        updateStage.value = AppUpdateInstallStage.error;
        updateSheetStatusMessage.value =
            'Direct APK install is supported on Android devices only.';
      case ApkInstallResult.failed:
        updateStage.value = AppUpdateInstallStage.error;
        updateSheetStatusMessage.value =
            'Could not launch the Android installer. Please tap Retry In-App Update.';
    }
  }

  void cancelInAppUpdateDownload() {
    _downloadCancelToken?.cancel('Cancelled by user');
  }

  Future<void> openUpdateWebsite() async {
    final service = _resolveAppUpdateService();
    if (service == null) return;
    await service.openWebsiteDownloads();
  }

  void syncDailyUsageQuota() {
    dailyQuota.value = _repository.getDailyUsageQuota();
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
    syncDailyUsageQuota();
    syncProPlan();
    await Future.wait<void>(<Future<void>>[
      syncNotificationPermission(),
      loadInstalledAppInfo(),
      loadReports(),
    ]);
  }

  StorageService? _resolveStorageService() {
    if (_storageService != null) return _storageService;
    if (Get.isRegistered<StorageService>()) {
      return Get.find<StorageService>();
    }
    return null;
  }

  void syncProPlan() {
    final storage = _resolveStorageService();
    final planId = storage?.getProSubscriptionPlanId() ?? '';
    activeProPlanId.value = planId;
    final expiresAt = planId.isNotEmpty
        ? storage?.getProSubscriptionExpiresAt()
        : null;
    final storedStart = planId.isNotEmpty
        ? storage?.getProSubscriptionStartedAt()
        : null;
    final parsed = PaywallPlanHelper.decodePlanId(planId);
    activeProStartedAt.value =
        storedStart ??
        (expiresAt != null && parsed != null
            ? PaywallPlanHelper.inferStartFromExpiry(parsed.cycle, expiresAt)
            : null);
    activeProExpiresAt.value = expiresAt;
  }

  Future<void> openPaywall() async {
    await Get.toNamed<void>(AppRoutes.paywall);
    syncProPlan();
    syncDailyUsageQuota();
  }

  Future<void> openActivePlan() async {
    await Get.toNamed<void>(AppRoutes.activePlan);
    syncProPlan();
    syncDailyUsageQuota();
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
