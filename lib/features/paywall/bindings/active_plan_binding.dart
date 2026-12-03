import 'package:get/get.dart';

import '../../../core/services/storage_service.dart';
import '../../../data/services/stripe_payment_service.dart';
import '../controllers/active_plan_controller.dart';

class ActivePlanBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ActivePlanController>(
      () => ActivePlanController(
        storageService: Get.isRegistered<StorageService>()
            ? Get.find<StorageService>()
            : null,
        stripePaymentService: Get.isRegistered<StripePaymentService>()
            ? Get.find<StripePaymentService>()
            : null,
      ),
    );
  }
}
