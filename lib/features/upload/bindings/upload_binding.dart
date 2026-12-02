import 'package:get/get.dart';

import '../../../core/services/notification_service.dart';
import '../../../data/repositories/medical_report_repository.dart';
import '../controllers/upload_controller.dart';

class UploadBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<UploadController>(
      () => UploadController(
        repository: Get.find<MedicalReportRepository>(),
        notificationService: Get.find<NotificationService>(),
      ),
    );
  }
}
