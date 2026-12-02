import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../common/enums/report_language.dart';
import '../../../core/services/storage_service.dart';

/// Coordinates the 3-step onboarding pager and pre-dashboard language setup
/// before advancing to the notification permission prompt.
class OnboardingController extends GetxController {
  OnboardingController({
    StorageService? storageService,
    VoidCallback? onNavigateNext,
  }) : _storageService = storageService,
       _onNavigateNext = onNavigateNext;

  static const int totalSteps = 3;

  final StorageService? _storageService;
  final VoidCallback? _onNavigateNext;

  final PageController pageController = PageController();
  final RxInt currentStep = 0.obs;
  final Rx<ReportLanguage> selectedLanguage = ReportLanguage.english.obs;

  bool get isFirstStep => currentStep.value == 0;
  bool get isLastStep => currentStep.value >= totalSteps - 1;

  @override
  void onInit() {
    super.onInit();
    final saved = _storageService?.getReportLanguage();
    if (saved != null) {
      selectedLanguage.value = saved;
    }
  }

  void onPageChanged(int index) {
    currentStep.value = index;
  }

  Future<void> selectLanguage(ReportLanguage language) async {
    selectedLanguage.value = language;
    await _storageService?.setReportLanguage(language);
  }

  void previousStep() {
    if (currentStep.value <= 0) return;
    final target = currentStep.value - 1;
    if (pageController.hasClients) {
      pageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      currentStep.value = target;
    }
  }

  void nextStep() {
    if (!isLastStep) {
      final target = currentStep.value + 1;
      if (pageController.hasClients) {
        pageController.animateToPage(
          target,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      } else {
        currentStep.value = target;
      }
      return;
    }
    proceedToNotificationPermission();
  }

  void skipOnboarding() {
    proceedToNotificationPermission();
  }

  void proceedToNotificationPermission() {
    if (_onNavigateNext != null) {
      _onNavigateNext();
      return;
    }
    Get.toNamed<void>(AppRoutes.notificationPermission);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
