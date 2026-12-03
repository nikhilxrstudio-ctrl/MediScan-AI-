import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../data/services/stripe_payment_service.dart';
import 'paywall_controller.dart';

/// Manages the dedicated Current Plan screen, reading prefetched subscription
/// dates from storage and handling explicit Stripe cancellation.
class ActivePlanController extends GetxController with ScrollCollapseMixin {
  ActivePlanController({
    StorageService? storageService,
    StripePaymentService? stripePaymentService,
  }) : _storageService = storageService,
       _stripePaymentService = stripePaymentService;

  final StorageService? _storageService;
  final StripePaymentService? _stripePaymentService;

  final RxString activePlanId = ''.obs;
  final RxString customerEmail = ''.obs;
  final RxString customerName = ''.obs;
  final RxString subscriptionId = ''.obs;
  final Rxn<DateTime> startedAt = Rxn<DateTime>();
  final Rxn<DateTime> expiresAt = Rxn<DateTime>();
  final RxBool isCanceling = false.obs;
  final RxnString actionError = RxnString();

  bool get isProActive => activePlanId.value.isNotEmpty;

  String get planName {
    final formatted = PaywallPlanHelper.formatPlanLabel(activePlanId.value);
    return formatted.isNotEmpty ? formatted : 'MediVault Pro';
  }

  String get priceLabel =>
      PaywallPlanHelper.priceLabelForId(activePlanId.value);

  bool get canUpgrade =>
      PaywallPlanHelper.hasAnyUpgradeAvailable(activePlanId.value);

  String get billingScheduleLabel {
    final parsed = PaywallPlanHelper.decodePlanId(activePlanId.value);
    if (parsed == null) return 'Recurring Billing';
    return parsed.cycle == PaywallBillingCycle.yearly
        ? 'Yearly Auto-Renewal'
        : 'Monthly Auto-Renewal';
  }

  DateTime? get effectiveStartDate {
    if (startedAt.value != null) return startedAt.value;
    final end = expiresAt.value;
    final parsed = PaywallPlanHelper.decodePlanId(activePlanId.value);
    if (end != null && parsed != null) {
      return PaywallPlanHelper.inferStartFromExpiry(parsed.cycle, end);
    }
    return null;
  }

  DateTime? get effectiveEndDate {
    if (expiresAt.value != null) return expiresAt.value;
    final parsed = PaywallPlanHelper.decodePlanId(activePlanId.value);
    final start = startedAt.value;
    if (start != null && parsed != null) {
      return PaywallPlanHelper.defaultExpiryFor(parsed.cycle, start);
    }
    return null;
  }

  String get formattedStartDate =>
      PaywallPlanHelper.formatExpiryDateTime(effectiveStartDate);

  String get formattedEndDate =>
      PaywallPlanHelper.formatExpiryDateTime(effectiveEndDate);

  String get remainingLabel =>
      PaywallPlanHelper.formatRemainingLabel(effectiveEndDate);

  double get cycleProgress {
    final start = effectiveStartDate;
    final end = effectiveEndDate;
    if (start == null || end == null) return 0.0;
    final totalMs = end.difference(start).inMilliseconds;
    if (totalMs <= 0) return 1.0;
    final elapsedMs = DateTime.now().difference(start).inMilliseconds;
    return (elapsedMs / totalMs).clamp(0.05, 1.0);
  }

  String get cycleDaysSummary {
    final start = effectiveStartDate;
    final end = effectiveEndDate;
    if (start == null || end == null) return '';
    final totalDays = end.difference(start).inDays;
    if (totalDays <= 0) return '';
    final elapsedDays = DateTime.now().difference(start).inDays + 1;
    final clampedDay = elapsedDays.clamp(1, totalDays);
    return 'Day $clampedDay of $totalDays';
  }

  @override
  void onInit() {
    super.onInit();
    initScrollCollapse();
    loadCachedPlan();
  }

  @override
  void onClose() {
    disposeScrollCollapse();
    super.onClose();
  }

  StorageService? _resolveStorage() {
    if (_storageService != null) return _storageService;
    if (Get.isRegistered<StorageService>()) {
      return Get.find<StorageService>();
    }
    return null;
  }

  StripePaymentService _resolveStripeService() {
    if (_stripePaymentService != null) return _stripePaymentService;
    if (Get.isRegistered<StripePaymentService>()) {
      return Get.find<StripePaymentService>();
    }
    return StripePaymentService();
  }

  void loadCachedPlan() {
    final storage = _resolveStorage();
    final planId = storage?.getProSubscriptionPlanId() ?? '';
    activePlanId.value = planId;
    customerEmail.value = storage?.getProCustomerEmail() ?? '';
    customerName.value = storage?.getProCustomerName() ?? '';
    subscriptionId.value = storage?.getProSubscriptionId() ?? '';
    startedAt.value = planId.isNotEmpty
        ? storage?.getProSubscriptionStartedAt()
        : null;
    expiresAt.value = planId.isNotEmpty
        ? storage?.getProSubscriptionExpiresAt()
        : null;
  }

  Future<void> syncLiveSubscriptionDetails() async {
    final changed = await _resolveStripeService().syncSubscriptionToStorage(
      _resolveStorage(),
    );
    if (changed) {
      loadCachedPlan();
    }
  }

  Future<void> openUpgradePaywall() async {
    await Get.toNamed<void>(AppRoutes.paywall);
    loadCachedPlan();
  }

  Future<bool> cancelActivePlan() async {
    if (isCanceling.value) return false;
    isCanceling.value = true;
    actionError.value = null;

    try {
      final storage = _resolveStorage();
      final subId = storage?.getProSubscriptionId() ?? '';
      final email = storage?.getProCustomerEmail() ?? '';

      if (subId.isNotEmpty || email.isNotEmpty) {
        final result = await _resolveStripeService().cancelSubscription(
          subscriptionId: subId.isNotEmpty ? subId : null,
          customerEmail: email.isNotEmpty ? email : null,
        );
        if (!result.succeeded) {
          actionError.value =
              result.errorMessage ?? 'Unable to cancel subscription right now.';
          return false;
        }
      }

      await storage?.clearProSubscription();
      activePlanId.value = '';
      subscriptionId.value = '';
      startedAt.value = null;
      expiresAt.value = null;
      return true;
    } finally {
      isCanceling.value = false;
    }
  }
}
