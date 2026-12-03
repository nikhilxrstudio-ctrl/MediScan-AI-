import 'package:get/get.dart';

import '../../../core/services/notification_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../data/repositories/medical_report_repository.dart';
import '../controllers/settings_controller.dart';

class SettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SettingsController>(
      () => SettingsController(
        repository: Get.find<MedicalReportRepository>(),
        notificationService: Get.isRegistered<NotificationService>()
            ? Get.find<NotificationService>()
            : null,
        storageService: Get.isRegistered<StorageService>()
            ? Get.find<StorageService>()
            : null,
      ),
      fenix: true,
    );
  }
}
