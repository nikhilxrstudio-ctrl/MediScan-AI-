import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'common/widgets/common_annotated_region.dart';
import 'core/database/app_database.dart';
import 'core/services/notification_service.dart';
import 'core/services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(CommonAnnotatedRegion.overlayStyle());
  await _initializeCoreServices();
  runApp(const MediScanApp());
}

Future<void> _initializeCoreServices() async {
  await Get.putAsync<AppDatabase>(
    () => AppDatabase().init(),
    permanent: true,
  );
  await Get.putAsync<StorageService>(
    () => StorageService().init(),
    permanent: true,
  );
  await Get.putAsync<NotificationService>(
    () => NotificationService().init(),
    permanent: true,
  );
}
