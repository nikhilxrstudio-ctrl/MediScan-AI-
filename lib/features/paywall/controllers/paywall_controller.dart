import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

import '../../../core/services/storage_service.dart';
import '../../../data/services/stripe_payment_service.dart';

/// Billing intervals supported across Plus and Premium plans.
enum PaywallBillingCycle {
  monthly(id: 'monthly', label: 'Monthly', periodSuffix: '/ mo'),
  yearly(
    id: 'yearly',
    label: 'Yearly',
    periodSuffix: '/ yr',
    discountTag: 'Save 16%',
  );

  const PaywallBillingCycle({
    required this.id,
    required this.label,
    required this.periodSuffix,
    this.discountTag,
  });

  final String id;
  final String label;
  final String periodSuffix;
  final String? discountTag;

  static PaywallBillingCycle? fromId(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    for (final cycle in PaywallBillingCycle.values) {
      if (cycle.id == normalized) return cycle;
    }
    return null;
  }
}

/// Feature entry rendered dynamically for the currently selected tier.
class PaywallFeatureItem {
  const PaywallFeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}

/// Subscription tiers available on the Paywall screen (INR pricing).
enum PaywallTier {
  plus(
    id: 'plus',
    name: 'MediVault Plus',
    shortTag: 'Starter',
    monthlyPrice: '₹99',
    yearlyPrice: '₹999',
    yearlyMonthlyEquivalent: '₹83 / mo billed yearly',
    monthlyCaption: 'Billed every month',
    features: <PaywallFeatureItem>[
      PaywallFeatureItem(
        icon: CupertinoIcons.doc_text_fill,
        title: '15 Report Scans / Day',
        subtitle: '5x daily capacity for prescriptions & lab PDFs',
      ),
      PaywallFeatureItem(
        icon: CupertinoIcons.cube_box_fill,
        title: '25 Medicine Scans / Day',
        subtitle: 'Front & back strip, bottle and box reader',
      ),
      PaywallFeatureItem(
        icon: CupertinoIcons.textformat,
        title: 'Up to 5 Output Languages',
        subtitle: 'English plus 4 regional languages',
      ),
      PaywallFeatureItem(
        icon: CupertinoIcons.info_circle_fill,
        title: 'Standard Dosage & Alerts',
        subtitle: 'Clear medicine schedules & general safety notes',
      ),
    ],
  ),
  premium(
    id: 'premium',
    name: 'MediVault Premium',
    shortTag: 'All-Access',
    monthlyPrice: '₹199',
    yearlyPrice: '₹1,999',
    yearlyMonthlyEquivalent: '₹167 / mo billed yearly',
    monthlyCaption: 'Billed every month',
    features: <PaywallFeatureItem>[
      PaywallFeatureItem(
        icon: CupertinoIcons.infinite,
        title: 'Unlimited Report & Lab Scans',
        subtitle: 'Zero daily caps on prescriptions & diagnostic PDFs',
      ),
      PaywallFeatureItem(
        icon: CupertinoIcons.sparkles,
        title: 'Unlimited Medicine Pack Scans',
        subtitle: 'Scan unlimited strips, bottles & boxes anytime',
      ),
      PaywallFeatureItem(
        icon: CupertinoIcons.bolt_fill,
        title: 'Priority AI & Deep Risk Guard',
        subtitle: 'Fastest Rx decoding, organ warnings & abnormal lab flags',
      ),
      PaywallFeatureItem(
        icon: CupertinoIcons.calendar_badge_plus,
        title: 'All 10 Languages + Caregiver Kit',
        subtitle: 'All 10 languages, calendar follow-ups & clinic call links',
      ),
    ],
  );

  const PaywallTier({
    required this.id,
    required this.name,
    required this.shortTag,
    required this.monthlyPrice,
    required this.yearlyPrice,
    required this.yearlyMonthlyEquivalent,
    required this.monthlyCaption,
    required this.features,
  });

  final String id;
  final String name;
  final String shortTag;
  final String monthlyPrice;
  final String yearlyPrice;
  final String yearlyMonthlyEquivalent;
  final String monthlyCaption;
  final List<PaywallFeatureItem> features;

  String priceFor(PaywallBillingCycle cycle) =>
      cycle == PaywallBillingCycle.yearly ? yearlyPrice : monthlyPrice;

  String captionFor(PaywallBillingCycle cycle) =>
      cycle == PaywallBillingCycle.yearly
      ? yearlyMonthlyEquivalent
      : monthlyCaption;

  static PaywallTier? fromId(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    for (final tier in PaywallTier.values) {
      if (tier.id == normalized) return tier;
    }
    return null;
  }
}

/// Helper parsing and formatting combined `<tier>_<cycle>` subscription IDs.
abstract final class PaywallPlanHelper {
  static String encodePlanId(PaywallTier tier, PaywallBillingCycle cycle) =>
      '${tier.id}_${cycle.id}';

  static ({PaywallTier tier, PaywallBillingCycle cycle})? decodePlanId(
    String? planId,
  ) {
    final raw = planId?.trim().toLowerCase() ?? '';
    if (raw.isEmpty) return null;
    final parts = raw.split('_');
    if (parts.length != 2) return null;
    final tier = PaywallTier.fromId(parts[0]);
    final cycle = PaywallBillingCycle.fromId(parts[1]);
    if (tier == null || cycle == null) return null;
    return (tier: tier, cycle: cycle);
  }

  static String formatPlanLabel(String? planId) {
    final parsed = decodePlanId(planId);
    if (parsed == null) return '';
    return '${parsed.tier.name} (${parsed.cycle.label})';
  }
}

/// Manages selected tier (`MediVault Plus` / `MediVault Premium`), billing
/// cycle (`Monthly` / `Yearly`), Stripe PaymentSheet checkout, and restore.
class PaywallController extends GetxController {
  PaywallController({
    StorageService? storageService,
    StripePaymentService? stripePaymentService,
  }) : _storageService = storageService,
       _stripePaymentService = stripePaymentService;

  final StorageService? _storageService;
  final StripePaymentService? _stripePaymentService;

  final Rx<PaywallTier> selectedTier = PaywallTier.premium.obs;
  final Rx<PaywallBillingCycle> selectedCycle = PaywallBillingCycle.yearly.obs;
  final RxString activePlanId = ''.obs;
  final RxString savedCustomerName = ''.obs;
  final RxString savedCustomerEmail = ''.obs;
  final RxBool isProcessing = false.obs;
  final RxnString checkoutError = RxnString();

  bool get isProActive => activePlanId.value.isNotEmpty;

  String get currentSelectedPlanId =>
      PaywallPlanHelper.encodePlanId(selectedTier.value, selectedCycle.value);

  bool get isSelectedPlanActive => activePlanId.value == currentSelectedPlanId;

  List<PaywallFeatureItem> get activeFeatures => selectedTier.value.features;

  @override
  void onInit() {
    super.onInit();
    _syncStoredPlan();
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

  void _syncStoredPlan() {
    final storage = _resolveStorage();
    final storedId = storage?.getProSubscriptionPlanId() ?? '';
    activePlanId.value = storedId;
    savedCustomerName.value = storage?.getProCustomerName() ?? '';
    savedCustomerEmail.value = storage?.getProCustomerEmail() ?? '';
    final parsed = PaywallPlanHelper.decodePlanId(storedId);
    if (parsed != null) {
      selectedTier.value = parsed.tier;
      selectedCycle.value = parsed.cycle;
    }
  }

  void selectTier(PaywallTier tier) {
    selectedTier.value = tier;
  }

  void selectBillingCycle(PaywallBillingCycle cycle) {
    selectedCycle.value = cycle;
  }

  Future<StripeCheckoutResult> startStripeCheckout({
    required String customerName,
    required String customerEmail,
  }) async {
    if (isProcessing.value) {
      return const StripeCheckoutResult.failure(
        'Checkout is already in progress.',
      );
    }

    isProcessing.value = true;
    checkoutError.value = null;
    try {
      final planId = currentSelectedPlanId;
      final result = await _resolveStripeService().subscribeWithPaymentSheet(
        planId: planId,
        customerName: customerName,
        customerEmail: customerEmail,
      );

      if (result.succeeded) {
        final finalPlanId = (result.planId ?? '').isNotEmpty
            ? result.planId!
            : planId;
        await _resolveStorage()?.saveStripeSubscriptionDetails(
          planId: finalPlanId,
          subscriptionId: result.subscriptionId,
          customerEmail: customerEmail.trim(),
          customerName: customerName.trim(),
        );
        activePlanId.value = finalPlanId;
        savedCustomerName.value = customerName.trim();
        savedCustomerEmail.value = customerEmail.trim();
      } else if (!result.cancelled && result.errorMessage != null) {
        checkoutError.value = result.errorMessage;
      }

      return result;
    } finally {
      isProcessing.value = false;
    }
  }

  Future<bool> restorePurchase({String? customerEmail}) async {
    if (isProcessing.value) return false;
    isProcessing.value = true;
    checkoutError.value = null;
    try {
      final storage = _resolveStorage();
      final storedSubId = storage?.getProSubscriptionId() ?? '';
      final emailToVerify =
          (customerEmail ?? storage?.getProCustomerEmail() ?? '').trim();

      if (storedSubId.isNotEmpty || emailToVerify.isNotEmpty) {
        final verification = await _resolveStripeService().verifySubscription(
          subscriptionId: storedSubId.isNotEmpty ? storedSubId : null,
          customerEmail: emailToVerify.isNotEmpty ? emailToVerify : null,
        );
        if (verification.active && verification.planId.isNotEmpty) {
          await storage?.saveStripeSubscriptionDetails(
            planId: verification.planId,
            subscriptionId: verification.subscriptionId,
            customerEmail: emailToVerify,
          );
          activePlanId.value = verification.planId;
          final parsed = PaywallPlanHelper.decodePlanId(verification.planId);
          if (parsed != null) {
            selectedTier.value = parsed.tier;
            selectedCycle.value = parsed.cycle;
          }
          if (emailToVerify.isNotEmpty) {
            savedCustomerEmail.value = emailToVerify;
          }
          return true;
        }
        if (verification.errorMessage != null) {
          checkoutError.value = verification.errorMessage;
        }
      }

      final storedId = storage?.getProSubscriptionPlanId() ?? '';
      activePlanId.value = storedId;
      final parsed = PaywallPlanHelper.decodePlanId(storedId);
      if (parsed != null) {
        selectedTier.value = parsed.tier;
        selectedCycle.value = parsed.cycle;
        return true;
      }
      return false;
    } finally {
      isProcessing.value = false;
    }
  }
}
