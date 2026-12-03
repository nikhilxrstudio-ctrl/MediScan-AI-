import 'package:get/get.dart';

import '../../../core/services/storage_service.dart';
import '../controllers/paywall_controller.dart';

class PaywallBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PaywallController>(
      () => PaywallController(
        storageService: Get.isRegistered<StorageService>()
            ? Get.find<StorageService>()
            : null,
      ),
    );
  }
}
