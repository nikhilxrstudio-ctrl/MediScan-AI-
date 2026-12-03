import 'package:get/get.dart';

import '../../features/analysis/bindings/analysis_binding.dart';
import '../../features/analysis/views/analysis_screen.dart';
import '../../features/history/bindings/history_binding.dart';
import '../../features/history/views/history_screen.dart';
import '../../features/home/bindings/home_binding.dart';
import '../../features/home/views/home_screen.dart';
import '../../features/notification_permission/bindings/notification_permission_binding.dart';
import '../../features/notification_permission/views/notification_permission_screen.dart';
import '../../features/onboarding/bindings/onboarding_binding.dart';
import '../../features/onboarding/views/onboarding_screen.dart';
import '../../features/paywall/bindings/active_plan_binding.dart';
import '../../features/paywall/bindings/paywall_binding.dart';
import '../../features/paywall/views/active_plan_screen.dart';
import '../../features/paywall/views/paywall_screen.dart';
import '../../features/settings/bindings/settings_binding.dart';
import '../../features/settings/views/settings_screen.dart';
import '../../features/splash/bindings/splash_binding.dart';
import '../../features/splash/views/splash_screen.dart';
import '../../features/upload/bindings/upload_binding.dart';
import '../../features/upload/views/upload_screen.dart';
import 'app_routes.dart';

/// Central GetX route registration mapping routes to screens and bindings.
abstract final class AppPages {
  static final List<GetPage<dynamic>> pages = <GetPage<dynamic>>[
    GetPage<void>(
      name: AppRoutes.splash,
      page: () => const SplashScreen(),
      binding: SplashBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.onboarding,
      page: () => const OnboardingScreen(),
      binding: OnboardingBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.notificationPermission,
      page: () => const NotificationPermissionScreen(),
      binding: NotificationPermissionBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.home,
      page: () => const HomeScreen(),
      binding: HomeBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.upload,
      page: () => const UploadScreen(),
      binding: UploadBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.analysis,
      page: () => const AnalysisScreen(),
      binding: AnalysisBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.history,
      page: () => const HistoryScreen(),
      binding: HistoryBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.settings,
      page: () => const SettingsScreen(),
      binding: SettingsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.paywall,
      page: () => const PaywallScreen(),
      binding: PaywallBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.activePlan,
      page: () => const ActivePlanScreen(),
      binding: ActivePlanBinding(),
    ),
  ];
}
