import 'package:get/get.dart';

import '../../../data/repositories/medical_report_repository.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(
      () => HomeController(
        repository: Get.find<MedicalReportRepository>(),
      ),
    );
    Get.lazyPut<SettingsController>(
      () => SettingsController(
        repository: Get.find<MedicalReportRepository>(),
      ),
    );
  }
}
