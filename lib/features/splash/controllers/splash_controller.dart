import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/services/storage_service.dart';
import '../../../data/services/stripe_payment_service.dart';

/// Handles startup navigation to either onboarding or the Home dashboard while
/// prefetching active Stripe subscription dates during the splash window.
class SplashController extends GetxController {
  SplashController({
    StorageService? storageService,
    StripePaymentService? stripePaymentService,
  }) : _storageService = storageService,
       _stripePaymentService = stripePaymentService;

  final StorageService? _storageService;
  final StripePaymentService? _stripePaymentService;

  @override
  void onReady() {
    super.onReady();
    _navigateNext();
  }

  StorageService? _resolveStorage() {
    if (_storageService != null) return _storageService;
    return Get.isRegistered<StorageService>() ? Get.find<StorageService>() : null;
  }

  StripePaymentService? _resolveStripeService() {
    if (_stripePaymentService != null) return _stripePaymentService;
    return Get.isRegistered<StripePaymentService>()
        ? Get.find<StripePaymentService>()
        : StripePaymentService();
  }

  Future<void> _prefetchSubscriptionStatus() async {
    final storage = _resolveStorage();
    if (storage == null) return;
    final subId = storage.getProSubscriptionId();
    final email = storage.getProCustomerEmail();
    if (subId.isEmpty && email.isEmpty) return;

    await _resolveStripeService()?.syncSubscriptionToStorage(storage);
  }

  Future<void> _navigateNext() async {
    await Future.wait<void>(<Future<void>>[
      Future<void>.delayed(const Duration(milliseconds: 1600)),
      _prefetchSubscriptionStatus().timeout(
        const Duration(milliseconds: 1500),
        onTimeout: () {},
      ),
    ]);
    if (isClosed) return;

    final storage = _resolveStorage();
    final onboardingDone = storage?.hasCompletedOnboarding() ?? false;

    Get.offAllNamed<void>(
      onboardingDone ? AppRoutes.home : AppRoutes.onboarding,
    );
  }
}
