import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';

/// Handles basic application startup transition to the Home screen.
class SplashController extends GetxController {
  @override
  void onReady() {
    super.onReady();
    _navigateToHome();
  }

  Future<void> _navigateToHome() async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!isClosed) {
      Get.offAllNamed<void>(AppRoutes.home);
    }
  }
}
