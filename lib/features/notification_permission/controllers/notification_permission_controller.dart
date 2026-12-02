import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../app/routes/app_routes.dart';
import '../../../common/enums/notification_permission_state.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/logger.dart';

export '../../../common/enums/notification_permission_state.dart';

typedef PermissionStatusReader = Future<PermissionStatus> Function();
typedef PermissionRequester = Future<PermissionStatus> Function();
typedef AppSettingsOpener = Future<bool> Function();

/// Manages notification permission prompts, denials, permanent denials, and
/// lifecycle sync after returning from device Settings.
class NotificationPermissionController extends GetxController
    with WidgetsBindingObserver {
  NotificationPermissionController({
    StorageService? storageService,
    NotificationService? notificationService,
    PermissionStatusReader? readStatus,
    PermissionRequester? requestStatus,
    AppSettingsOpener? openSettings,
    VoidCallback? onCompleteNavigation,
  }) : _storageService = storageService,
       _notificationService = notificationService,
       _readStatus = readStatus,
       _requestStatus = requestStatus,
       _openSettings = openSettings,
       _onCompleteNavigation = onCompleteNavigation;

  final StorageService? _storageService;
  final NotificationService? _notificationService;
  final PermissionStatusReader? _readStatus;
  final PermissionRequester? _requestStatus;
  final AppSettingsOpener? _openSettings;
  final VoidCallback? _onCompleteNavigation;

  final Rx<NotificationPermissionUiState> uiState =
      NotificationPermissionUiState.prompt.obs;
  final RxBool isProcessing = false.obs;

  bool _hasRequestedOnce = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    syncPermissionStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      syncPermissionStatus();
    }
  }

  /// Syncs the current OS notification permission status into [uiState].
  Future<void> syncPermissionStatus() async {
    try {
      final status = await (_readStatus != null
          ? _readStatus()
          : Permission.notification.status);
      _applyPermissionStatus(status, fromExplicitRequest: false);
      if (status.isGranted || status.isProvisional) {
        await _notificationService?.init();
      }
    } on MissingPluginException {
      // Safe no-op in headless unit tests without platform channels.
    } on PlatformException catch (e) {
      AppLogger.warning(
        'Unable to read notification permission status: ${e.message ?? e.code}',
        tag: 'Permissions',
      );
    }
  }

  /// Requests OS notification permission or opens system Settings when
  /// permanently denied.
  Future<void> handlePrimaryAction() async {
    if (isProcessing.value) return;

    final current = uiState.value;
    if (current == NotificationPermissionUiState.granted) {
      await completeOnboarding();
      return;
    }
    if (current == NotificationPermissionUiState.permanentlyDenied) {
      await openDeviceSettings();
      return;
    }

    isProcessing.value = true;
    _hasRequestedOnce = true;
    try {
      final status = await (_requestStatus != null
          ? _requestStatus()
          : Permission.notification.request());
      _applyPermissionStatus(status, fromExplicitRequest: true);

      if (status.isGranted || status.isProvisional) {
        await _notificationService?.setMutedByUser(false);
        await _notificationService?.init();
        await completeOnboarding();
      }
    } on MissingPluginException {
      uiState.value = NotificationPermissionUiState.denied;
    } on PlatformException catch (e) {
      AppLogger.warning(
        'Notification permission request failed: ${e.message ?? e.code}',
        tag: 'Permissions',
      );
      uiState.value = NotificationPermissionUiState.denied;
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> openDeviceSettings() async {
    isProcessing.value = true;
    try {
      await (_openSettings != null ? _openSettings() : openAppSettings());
    } on MissingPluginException {
      // Safe no-op in tests.
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> completeOnboarding() async {
    await _storageService?.setOnboardingCompleted(true);
    if (_onCompleteNavigation != null) {
      _onCompleteNavigation();
      return;
    }
    Get.offAllNamed<void>(
      AppRoutes.home,
      arguments: const <String, bool>{'fromOnboardingPermission': true},
    );
  }

  void _applyPermissionStatus(
    PermissionStatus status, {
    required bool fromExplicitRequest,
  }) {
    if (status.isGranted || status.isProvisional) {
      uiState.value = NotificationPermissionUiState.granted;
      return;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      uiState.value = NotificationPermissionUiState.permanentlyDenied;
      return;
    }
    if (fromExplicitRequest || _hasRequestedOnce) {
      uiState.value = NotificationPermissionUiState.denied;
      return;
    }
    uiState.value = NotificationPermissionUiState.prompt;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
