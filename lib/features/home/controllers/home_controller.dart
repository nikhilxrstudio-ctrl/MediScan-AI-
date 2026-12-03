import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../app/routes/app_routes.dart';
import '../../../common/enums/app_status.dart';
import '../../../common/enums/notification_permission_state.dart';
import '../../../common/enums/upload_scan_mode.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../data/models/medical_report_model.dart';
import '../../../data/repositories/medical_report_repository.dart';
import '../../settings/controllers/settings_controller.dart';

typedef HomePermissionStatusReader = Future<PermissionStatus> Function();
typedef HomePermissionRequester = Future<PermissionStatus> Function();
typedef HomeAppSettingsOpener = Future<bool> Function();

/// Coordinates Home tab navigation, scroll-aware AppBar title state,
/// recent medical reports preview, and app-open notification prompts.
class HomeController extends GetxController
    with
        ScrollCollapseMixin,
        GetSingleTickerProviderStateMixin,
        WidgetsBindingObserver {
  HomeController({
    required MedicalReportRepository repository,
    NotificationService? notificationService,
    HomePermissionStatusReader? readPermissionStatus,
    HomePermissionRequester? requestPermissionStatus,
    HomeAppSettingsOpener? openSettings,
  }) : _repository = repository,
       _notificationService = notificationService,
       _readPermissionStatus = readPermissionStatus,
       _requestPermissionStatus = requestPermissionStatus,
       _openSettings = openSettings;

  final MedicalReportRepository _repository;
  final NotificationService? _notificationService;
  final HomePermissionStatusReader? _readPermissionStatus;
  final HomePermissionRequester? _requestPermissionStatus;
  final HomeAppSettingsOpener? _openSettings;

  late final TabController tabController;
  final RxInt currentTabIndex = 0.obs;
  final Rx<AppStatus> status = AppStatus.initial.obs;
  final RxList<MedicalReportModel> recentReports = <MedicalReportModel>[].obs;
  final RxString errorMessage = ''.obs;

  final RxBool showNotificationPrompt = false.obs;
  final Rx<NotificationPermissionUiState> notificationOsState =
      NotificationPermissionUiState.prompt.obs;

  Worker? _reportsWorker;
  bool _hasPromptedOnOpen = false;
  bool _lastKnownOsGranted = true;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    tabController = TabController(length: 2, vsync: this);
    tabController.addListener(_onTabChanged);
    initScrollCollapse();
    loadRecentReports();
    _reportsWorker = ever<int>(
      _repository.reportsVersion,
      (_) => loadRecentReports(),
    );
  }

  @override
  void onReady() {
    super.onReady();
    final args = Get.arguments;
    final fromOnboardingPermission =
        args is Map && args['fromOnboardingPermission'] == true;
    checkNotificationPrompt(isInitialOpen: !fromOnboardingPermission);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkNotificationPrompt(isAppResume: true);
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    tabController.removeListener(_onTabChanged);
    tabController.dispose();
    disposeScrollCollapse();
    _reportsWorker?.dispose();
    super.onClose();
  }

  void _onTabChanged() {
    if (currentTabIndex.value != tabController.index) {
      currentTabIndex.value = tabController.index;
      if (tabController.index == 1 && Get.isRegistered<SettingsController>()) {
        final settings = Get.find<SettingsController>();
        settings.syncNotificationPermission();
        settings.syncProPlan();
        settings.syncDailyUsageQuota();
      }
    }
  }

  /// Navigates back to the Home tab when the user presses Back on Settings.
  void switchToHomeTab() {
    if (tabController.index != 0) {
      tabController.animateTo(0);
    }
  }

  /// Checks both app-side mute preference and live OS notification permission.
  /// Prompts the allow-notifications sheet on app open if either is off, or on
  /// app resume if notifications were just denied in device Settings.
  Future<void> checkNotificationPrompt({
    bool isInitialOpen = false,
    bool isAppResume = false,
  }) async {
    final service = _resolveNotificationService();
    final isMutedInApp = service?.isMutedByUser ?? false;

    PermissionStatus osStatus;
    try {
      osStatus = await (_readPermissionStatus != null
          ? _readPermissionStatus()
          : Permission.notification.status);
    } on MissingPluginException {
      return;
    }

    final isOsGranted = osStatus.isGranted || osStatus.isProvisional;
    _applyOsStatus(osStatus);
    if (isOsGranted) {
      await service?.init();
    }

    final deniedDuringResume = isAppResume && _lastKnownOsGranted && !isOsGranted;
    final shouldPromptOnOpen =
        isInitialOpen && !_hasPromptedOnOpen && (isMutedInApp || !isOsGranted);

    _lastKnownOsGranted = isOsGranted;

    if (shouldPromptOnOpen || deniedDuringResume) {
      _hasPromptedOnOpen = true;
      showNotificationPrompt.value = true;
    }
  }

  /// Enables in-app notifications and requests live OS permission when tapped
  /// inside the bottom sheet on Home.
  Future<bool> allowNotificationsFromSheet() async {
    final service = _resolveNotificationService();
    await service?.setMutedByUser(false);

    bool granted;
    try {
      final current = await (_readPermissionStatus != null
          ? _readPermissionStatus()
          : Permission.notification.status);
      if (current.isGranted || current.isProvisional) {
        _applyOsStatus(current);
        _lastKnownOsGranted = true;
        await service?.init();
        granted = true;
      } else {
        final requested = await (_requestPermissionStatus != null
            ? _requestPermissionStatus()
            : Permission.notification.request());
        _applyOsStatus(requested);
        granted = requested.isGranted || requested.isProvisional;
        _lastKnownOsGranted = granted;
        if (granted) {
          await service?.init();
        }
      }
    } on MissingPluginException {
      granted = false;
    }

    if (Get.isRegistered<SettingsController>()) {
      await Get.find<SettingsController>().syncNotificationPermission();
    }
    return granted;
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

  void _applyOsStatus(PermissionStatus status) {
    if (status.isGranted || status.isProvisional) {
      notificationOsState.value = NotificationPermissionUiState.granted;
    } else if (status.isPermanentlyDenied || status.isRestricted) {
      notificationOsState.value =
          NotificationPermissionUiState.permanentlyDenied;
    } else {
      notificationOsState.value = NotificationPermissionUiState.denied;
    }
  }

  Future<void> loadRecentReports() async {
    status.value = AppStatus.loading;
    errorMessage.value = '';

    try {
      final reports = await _repository.getReportHistory();
      recentReports.assignAll(reports.take(5));
      status.value = recentReports.isEmpty ? AppStatus.empty : AppStatus.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      status.value = AppStatus.error;
    } catch (_) {
      errorMessage.value = 'Unable to load recent reports right now.';
      status.value = AppStatus.error;
    }
  }

  Future<void> goToUpload() async {
    await Get.toNamed<void>(AppRoutes.upload, arguments: UploadScanMode.report);
    await loadRecentReports();
  }

  Future<void> goToMedicineScan() async {
    await Get.toNamed<void>(
      AppRoutes.upload,
      arguments: UploadScanMode.medicine,
    );
    await loadRecentReports();
  }

  Future<void> goToHistory() async {
    await Get.toNamed<void>(AppRoutes.history);
    await loadRecentReports();
  }

  void openReport(MedicalReportModel report) {
    Get.toNamed<void>(AppRoutes.analysis, arguments: report);
  }
}
