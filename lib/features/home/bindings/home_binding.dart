import 'package:get/get.dart';

import '../../../core/services/notification_service.dart';
import '../../../data/repositories/medical_report_repository.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    final notificationService = Get.isRegistered<NotificationService>()
        ? Get.find<NotificationService>()
        : null;

    Get.lazyPut<HomeController>(
      () => HomeController(
        repository: Get.find<MedicalReportRepository>(),
        notificationService: notificationService,
      ),
      fenix: true,
    );
    Get.lazyPut<SettingsController>(
      () => SettingsController(
        repository: Get.find<MedicalReportRepository>(),
        notificationService: notificationService,
      ),
      fenix: true,
    );
  }
}
