import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import '../../core/network/api_client.dart';
import '../../core/services/app_update_service.dart';
import '../../core/services/device_action_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/storage_service.dart';
import '../../data/repositories/medical_report_repository.dart';
import '../../data/services/ai_service.dart';
import '../../data/services/document_extraction_service.dart';
import '../../data/services/local_report_service.dart';
import '../../data/services/stripe_payment_service.dart';
import '../../features/settings/controllers/settings_controller.dart';

/// Registers permanent core dependencies, services, and repositories at startup.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ApiClient>(
      () => ApiClient(),
      fenix: true,
    );

    Get.lazyPut<DeviceActionService>(
      () => DeviceActionService(),
      fenix: true,
    );

    Get.lazyPut<AppUpdateService>(
      () => AppUpdateService(
        deviceActionService: Get.find<DeviceActionService>(),
      ),
      fenix: true,
    );

    Get.lazyPut<AiService>(
      () => AiService(apiClient: Get.find<ApiClient>()),
      fenix: true,
    );

    Get.lazyPut<StripePaymentService>(
      () => StripePaymentService(),
      fenix: true,
    );

    Get.lazyPut<DocumentExtractionService>(
      () => DocumentExtractionService(),
      fenix: true,
    );

    Get.lazyPut<LocalReportService>(
      () => LocalReportService(appDatabase: Get.find<AppDatabase>()),
      fenix: true,
    );

    Get.lazyPut<MedicalReportRepository>(
      () => MedicalReportRepository(
        aiService: Get.find<AiService>(),
        localReportService: Get.find<LocalReportService>(),
        storageService: Get.find<StorageService>(),
        documentExtractionService: Get.find<DocumentExtractionService>(),
      ),
      fenix: true,
    );

    // Ensure NotificationService is resolved if not already registered.
    if (!Get.isRegistered<NotificationService>()) {
      Get.put<NotificationService>(NotificationService(), permanent: true);
    }

    Get.lazyPut<SettingsController>(
      () => SettingsController(
        repository: Get.find<MedicalReportRepository>(),
        notificationService: Get.find<NotificationService>(),
        appUpdateService: Get.find<AppUpdateService>(),
      ),
      fenix: true,
    );
  }
}
