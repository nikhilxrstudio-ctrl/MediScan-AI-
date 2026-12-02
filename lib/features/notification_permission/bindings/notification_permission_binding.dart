import 'package:get/get.dart';

import '../../../core/services/notification_service.dart';
import '../../../core/services/storage_service.dart';
import '../controllers/notification_permission_controller.dart';

class NotificationPermissionBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<NotificationPermissionController>(
      () => NotificationPermissionController(
        storageService: Get.find<StorageService>(),
        notificationService: Get.find<NotificationService>(),
      ),
    );
  }
}
