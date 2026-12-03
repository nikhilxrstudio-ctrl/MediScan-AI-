import 'package:get/get.dart';

import '../../../core/services/storage_service.dart';
import '../../../data/services/stripe_payment_service.dart';
import '../controllers/splash_controller.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<SplashController>(
      SplashController(
        storageService: Get.find<StorageService>(),
        stripePaymentService: Get.isRegistered<StripePaymentService>()
            ? Get.find<StripePaymentService>()
            : null,
      ),
    );
  }
}
