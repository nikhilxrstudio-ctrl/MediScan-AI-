import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/services/storage_service.dart';

/// Handles startup navigation to either onboarding or the Home dashboard.
class SplashController extends GetxController {
  SplashController({StorageService? storageService})
    : _storageService = storageService;

  final StorageService? _storageService;

  @override
  void onReady() {
    super.onReady();
    _navigateNext();
  }

  Future<void> _navigateNext() async {
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (isClosed) return;

    final storage = _storageService ??
        (Get.isRegistered<StorageService>() ? Get.find<StorageService>() : null);
    final onboardingDone = storage?.hasCompletedOnboarding() ?? false;

    Get.offAllNamed<void>(
      onboardingDone ? AppRoutes.home : AppRoutes.onboarding,
    );
  }
}
