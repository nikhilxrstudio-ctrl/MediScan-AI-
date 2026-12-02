import 'package:get/get.dart';

import '../../../core/services/device_action_service.dart';
import '../controllers/analysis_controller.dart';

class AnalysisBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AnalysisController>(
      () => AnalysisController(
        deviceActionService: Get.isRegistered<DeviceActionService>()
            ? Get.find<DeviceActionService>()
            : DeviceActionService(),
      ),
    );
  }
}
