import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/widgets/common_annotated_region.dart';
import '../../../common/widgets/common_button.dart';
import '../../../common/widgets/common_card.dart';
import '../../../common/widgets/common_text.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../controllers/paywall_controller.dart';
import 'widgets/stripe_checkout_sheet.dart';

class PaywallScreen extends GetView<PaywallController> {
  const PaywallScreen({
    super.key,
    this.customCardFieldBuilder,
  });

  final CheckoutCardFieldBuilder? customCardFieldBuilder;

  @override
  Widget build(BuildContext context) {
    return CommonAnnotatedRegion(
      child: CommonTopBackdrop(
        height: 240.h,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              children: <Widget>[
                _buildTopBar(context),
                Expanded(
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      final minBodyHeight =
                          (constraints.maxHeight - 14.h).clamp(
                            0.0,
                            double.infinity,
                          );
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          AppDimensions.lg,
                          2.h,
                          AppDimensions.lg,
                          12.h,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: minBodyHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  _buildCompactHero(),
                                  Obx(() {
                                    if (!controller.isProActive) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: EdgeInsets.only(top: 8.h),
                                      child: _ActivePlanBanner(
                                        planLabel:
                                            PaywallPlanHelper.formatPlanLabel(
                                              controller.activePlanId.value,
                                            ),
                                        expiresAt: controller
                                            .activePlanExpiresAt
                                            .value,
                                      ),
                                    );
                                  }),
                                  SizedBox(height: 10.h),
                                  Obx(
                                    () => _TierSegmentedTabs(
                                      selectedTier:
                                          controller.selectedTier.value,
                                      onSelect: controller.selectTier,
                                    ),
                                  ),
                                  SizedBox(height: 12.h),
                                  Obx(
                                    () => _DynamicFeaturesCard(
                                      tier: controller.selectedTier.value,
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: EdgeInsets.only(top: 12.h),
                                child: Obx(() {
                                  final selectedTier =
                                      controller.selectedTier.value;
                                  final selectedCycle =
                                      controller.selectedCycle.value;
                                  final activeId =
                                      controller.activePlanId.value;
                                  final isProActive = controller.isProActive;
                                  final isTierUpgradeAvailable = controller
                                      .isSelectedTierUpgradeAvailable;

                                  if (isProActive) {
                                    if (isTierUpgradeAvailable) {
                                      return _BillingCycleCard(
                                        tier: selectedTier,
                                        cycle: PaywallBillingCycle.yearly,
                                        isSelected: true,
                                        isCurrentPlan: false,
                                        customBadgeText: 'Upgrade to Yearly',
                                        onTap: () => controller
                                            .selectBillingCycle(
                                              PaywallBillingCycle.yearly,
                                            ),
                                      );
                                    }
                                    return _ActiveTierStatusCard(
                                      selectedTier: selectedTier,
                                      activePlanId: activeId,
                                    );
                                  }

                                  return IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        Expanded(
                                          child: _BillingCycleCard(
                                            tier: selectedTier,
                                            cycle: PaywallBillingCycle.monthly,
                                            isSelected:
                                                selectedCycle ==
                                                PaywallBillingCycle.monthly,
                                            isCurrentPlan:
                                                activeId ==
                                                PaywallPlanHelper.encodePlanId(
                                                  selectedTier,
                                                  PaywallBillingCycle.monthly,
                                                ),
                                            isDowngrade:
                                                PaywallPlanHelper.isDowngrade(
                                                  activePlanId: activeId,
                                                  targetTier: selectedTier,
                                                  targetCycle:
                                                      PaywallBillingCycle
                                                          .monthly,
                                                ),
                                            onTap: () => controller
                                                .selectBillingCycle(
                                                  PaywallBillingCycle.monthly,
                                                ),
                                          ),
                                        ),
                                        SizedBox(width: 10.w),
                                        Expanded(
                                          child: _BillingCycleCard(
                                            tier: selectedTier,
                                            cycle: PaywallBillingCycle.yearly,
                                            isSelected:
                                                selectedCycle ==
                                                PaywallBillingCycle.yearly,
                                            isCurrentPlan:
                                                activeId ==
                                                PaywallPlanHelper.encodePlanId(
                                                  selectedTier,
                                                  PaywallBillingCycle.yearly,
                                                ),
                                            isDowngrade:
                                                PaywallPlanHelper.isDowngrade(
                                                  activePlanId: activeId,
                                                  targetTier: selectedTier,
                                                  targetCycle:
                                                      PaywallBillingCycle
                                                          .yearly,
                                                ),
                                            onTap: () => controller
                                                .selectBillingCycle(
                                                  PaywallBillingCycle.yearly,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                _buildBottomActionBar(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppDimensions.lg, 6.h, AppDimensions.lg, 2.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          TextButton(
            onPressed: () => _handleRestoreTap(context),
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: CommonText(
              'Restore',
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          Material(
            color: AppColors.surface.withValues(alpha: 0.9),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () => Get.back<void>(),
              customBorder: const CircleBorder(),
              child: Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(
                  CupertinoIcons.xmark,
                  size: 15.sp,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactHero() {
    return Column(
      children: <Widget>[
        Container(
          width: 44.w,
          height: 44.w,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[AppColors.primary, AppColors.secondary],
            ),
            borderRadius: BorderRadius.circular(14.r),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.24),
                blurRadius: 14.r,
                offset: Offset(0, 6.h),
              ),
            ],
          ),
          child: Icon(
            CupertinoIcons.sparkles,
            size: 22.sp,
            color: AppColors.surface,
          ),
        ),
        SizedBox(height: 8.h),
        CommonText(
          'Upgrade MediVault AI',
          fontSize: 19.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 3.h),
        Obx(
          () => CommonText(
            controller.isProActive
                ? 'Active plan detected • Upgrade to Yearly anytime (no downgrades).'
                : 'Choose Plus or Premium, then pick Monthly or Yearly billing.',
            fontSize: 11.5.sp,
            color: AppColors.textSecondary,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActionBar(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.lg,
        10.h,
        AppDimensions.lg,
        10.h,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.9)),
        ),
      ),
      child: Obx(() {
        final tier = controller.selectedTier.value;
        final cycle = controller.selectedCycle.value;
        final isAlreadyActive = controller.isSelectedPlanActive;
        final isDowngrade = controller.isSelectedPlanDowngrade;
        final isProActive = controller.isProActive;
        final isProcessing = controller.isProcessing.value;
        final shortTierName = tier == PaywallTier.plus ? 'Plus' : 'Premium';
        final compactPeriod = cycle.periodSuffix.replaceAll(' ', '');

        final String ctaTitle;
        final bool ctaEnabled;
        final IconData ctaIcon;
        final String footerText;

        if (isAlreadyActive) {
          ctaTitle = '$shortTierName (${cycle.label}) Active';
          ctaEnabled = false;
          ctaIcon = CupertinoIcons.checkmark_seal_fill;
          final expiryText = PaywallPlanHelper.formatExpiryDateTime(
            controller.activePlanExpiresAt.value,
          );
          final remainingText = PaywallPlanHelper.formatRemainingLabel(
            controller.activePlanExpiresAt.value,
          );
          footerText = expiryText.isNotEmpty
              ? 'Expires: $expiryText${remainingText.isNotEmpty ? ' ($remainingText)' : ''}'
              : 'Your active plan is unlocked on this device';
        } else if (isDowngrade) {
          ctaTitle = 'Upgrade Only • No Downgrades';
          ctaEnabled = false;
          ctaIcon = CupertinoIcons.lock_fill;
          footerText =
              'Active: ${PaywallPlanHelper.formatPlanLabel(controller.activePlanId.value)} • Select a higher plan to upgrade';
        } else if (isProActive) {
          ctaTitle =
              'Upgrade to $shortTierName • ${tier.priceFor(cycle)}$compactPeriod';
          ctaEnabled = true;
          ctaIcon = CupertinoIcons.arrow_up_circle_fill;
          footerText =
              'Upgrades your active plan immediately • Downgrades disabled';
        } else {
          ctaTitle =
              'Continue with $shortTierName • ${tier.priceFor(cycle)}$compactPeriod';
          ctaEnabled = true;
          ctaIcon = CupertinoIcons.sparkles;
          footerText =
              'Cancel anytime • Offline health vault stays private on device';
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CommonButton(
              title: ctaTitle,
              height: 46.h,
              fontSize: 13.sp,
              icon: ctaIcon,
              isLoading: isProcessing,
              isEnabled: ctaEnabled,
              onPressed: ctaEnabled
                  ? () => _handleSubscribeTap(context)
                  : null,
            ),
            SizedBox(height: 6.h),
            CommonText(
              footerText,
              fontSize: 10.5.sp,
              color: AppColors.textSecondary,
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ],
        );
      }),
    );
  }

  Future<void> _handleSubscribeTap(BuildContext context) async {
    final tier = controller.selectedTier.value;
    final cycle = controller.selectedCycle.value;
    final isUpgrade = controller.isProActive;

    await StripeCheckoutSheet.show(
      title: isUpgrade ? 'Upgrade Subscription' : 'Complete Subscription',
      tier: tier,
      cycle: cycle,
      initialName: controller.savedCustomerName.value,
      initialEmail: controller.savedCustomerEmail.value,
      onPrepareSdk: controller.prepareStripeSdk,
      cardFieldBuilder: customCardFieldBuilder,
      onConfirmPay: (String name, String email) async {
        final result = await controller.startStripeCheckout(
          customerName: name,
          customerEmail: email,
        );
        if (Get.isBottomSheetOpen ?? false) {
          Get.back<void>();
        }
        if (!context.mounted) return;
        if (result.succeeded) {
          final planLabel = PaywallPlanHelper.formatPlanLabel(
            controller.activePlanId.value,
          );
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text('$planLabel activated via Stripe.')),
          );
          Get.back<void>();
        } else if (!result.cancelled) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text(
                result.errorMessage ?? 'Stripe payment could not be completed.',
              ),
            ),
          );
        }
      },
    );
  }

  Future<void> _handleRestoreTap(BuildContext context) async {
    await StripeRestoreSheet.show(
      initialEmail: controller.savedCustomerEmail.value,
      onRestore: (String email) async {
        final restored = await controller.restorePurchase(customerEmail: email);
        if (Get.isBottomSheetOpen ?? false) {
          Get.back<void>();
        }
        if (!context.mounted) return;
        final error = controller.checkoutError.value;
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              restored
                  ? 'Your MediVault subscription has been restored.'
                  : (error ?? 'No active MediVault subscription found for $email.'),
            ),
          ),
        );
      },
    );
  }
}

class _TierSegmentedTabs extends StatelessWidget {
  const _TierSegmentedTabs({
    required this.selectedTier,
    required this.onSelect,
  });

  final PaywallTier selectedTier;
  final ValueChanged<PaywallTier> onSelect;

  @override
  Widget build(BuildContext context) {
    final isPremium = selectedTier == PaywallTier.premium;

    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment:
                  isPremium ? Alignment.centerRight : Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusPill,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.24),
                        blurRadius: 10.r,
                        offset: Offset(0, 3.h),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: PaywallTier.values
                .map((tier) {
                  final isSelected = selectedTier == tier;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => onSelect(tier),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 9.h,
                          horizontal: 6.w,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              tier == PaywallTier.premium
                                  ? CupertinoIcons.sparkles
                                  : CupertinoIcons.star_fill,
                              size: 13.5.sp,
                              color: isSelected
                                  ? AppColors.surface
                                  : AppColors.textSecondary,
                            ),
                            SizedBox(width: 5.w),
                            Flexible(
                              child: CommonText(
                                tier.name,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w700,
                                maxLines: 1,
                                color: isSelected
                                    ? AppColors.surface
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                })
                .toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _DynamicFeaturesCard extends StatelessWidget {
  const _DynamicFeaturesCard({required this.tier});

  final PaywallTier tier;

  @override
  Widget build(BuildContext context) {
    final features = tier.features;

    return CommonCard(
      padding: EdgeInsets.all(13.w),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: CommonText(
                    '${tier.name} Features',
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    maxLines: 1,
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.w,
                    vertical: 2.5.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusPill,
                    ),
                  ),
                  child: CommonText(
                    tier.shortTag,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
            SizedBox(height: 11.h),
            for (var i = 0; i < features.length; i++) ...<Widget>[
              _FeatureItemRow(item: features[i]),
              if (i < features.length - 1)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  child: Divider(
                    height: 1,
                    color: AppColors.border.withValues(alpha: 0.8),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeatureItemRow extends StatelessWidget {
  const _FeatureItemRow({required this.item});

  final PaywallFeatureItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 31.w,
          height: 31.w,
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(9.r),
          ),
          child: Icon(
            item.icon,
            size: 15.sp,
            color: AppColors.primary,
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              CommonText(
                item.title,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                maxLines: 1,
              ),
              SizedBox(height: 1.5.h),
              CommonText(
                item.subtitle,
                fontSize: 10.5.sp,
                color: AppColors.textSecondary,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BillingCycleCard extends StatelessWidget {
  const _BillingCycleCard({
    required this.tier,
    required this.cycle,
    required this.isSelected,
    required this.isCurrentPlan,
    this.isDowngrade = false,
    this.customBadgeText,
    required this.onTap,
  });

  final PaywallTier tier;
  final PaywallBillingCycle cycle;
  final bool isSelected;
  final bool isCurrentPlan;
  final bool isDowngrade;
  final String? customBadgeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeText = isCurrentPlan
        ? 'Active'
        : isDowngrade
        ? 'Downgrade Off'
        : (customBadgeText ?? cycle.discountTag ?? 'Flexible');
    final badgeBg = isCurrentPlan
        ? AppColors.successTint
        : isDowngrade
        ? AppColors.background
        : isSelected
        ? AppColors.primary
        : AppColors.primaryTint;
    final badgeFg = isCurrentPlan
        ? AppColors.success
        : isDowngrade
        ? AppColors.textSecondary
        : isSelected
        ? AppColors.surface
        : AppColors.primary;

    return CommonCard(
      onTap: onTap,
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 11.h),
      backgroundColor: isDowngrade
          ? AppColors.background
          : isSelected
          ? AppColors.secondaryTint
          : AppColors.surface,
      borderColor: isSelected
          ? (isDowngrade ? AppColors.border : AppColors.primary)
          : AppColors.border.withValues(alpha: 0.95),
      child: Opacity(
        opacity: isDowngrade ? 0.65 : 1.0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusPill,
                      ),
                    ),
                    child: CommonText(
                      badgeText,
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                      maxLines: 1,
                    ),
                  ),
                ),
                SizedBox(width: 6.w),
                Icon(
                  isDowngrade
                      ? CupertinoIcons.lock_fill
                      : isSelected
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.circle,
                  size: isDowngrade ? 15.sp : 18.sp,
                  color: isDowngrade
                      ? AppColors.textSecondary
                      : isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ],
            ),
            SizedBox(height: 8.h),
            CommonText(
              cycle.label,
              fontSize: 13.5.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              maxLines: 1,
            ),
            SizedBox(height: 4.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  CommonText(
                    tier.priceFor(cycle),
                    fontSize: 17.5.sp,
                    fontWeight: FontWeight.w700,
                    color: isSelected && !isDowngrade
                        ? AppColors.primary
                        : AppColors.textPrimary,
                  ),
                  SizedBox(width: 3.w),
                  CommonText(
                    cycle.periodSuffix,
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            SizedBox(height: 3.h),
            CommonText(
              tier.captionFor(cycle),
              fontSize: 10.sp,
              color: AppColors.textSecondary,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveTierStatusCard extends StatelessWidget {
  const _ActiveTierStatusCard({
    required this.selectedTier,
    required this.activePlanId,
  });

  final PaywallTier selectedTier;
  final String activePlanId;

  @override
  Widget build(BuildContext context) {
    final parsed = PaywallPlanHelper.decodePlanId(activePlanId);
    final isSameTier = parsed?.tier == selectedTier;
    final hasAnyUpgrade = PaywallPlanHelper.hasAnyUpgradeAvailable(activePlanId);

    final String badgeLabel;
    final String headline;
    final String subtitle;
    final IconData icon;
    final Color accentColor;
    final Color tintColor;

    if (isSameTier) {
      badgeLabel = 'Current Plan Active';
      headline = PaywallPlanHelper.formatPlanLabel(activePlanId);
      subtitle = hasAnyUpgrade
          ? 'Highest cycle unlocked for ${selectedTier.name}. Select MediVault Premium to upgrade Yearly.'
          : 'You already have our highest Yearly plan unlocked.';
      icon = CupertinoIcons.checkmark_seal_fill;
      accentColor = AppColors.success;
      tintColor = AppColors.successTint;
    } else {
      badgeLabel = 'Included in Your Active Plan';
      headline = 'No Downgrades Available';
      subtitle =
          'Active: ${PaywallPlanHelper.formatPlanLabel(activePlanId)} • Select MediVault Premium to upgrade Yearly.';
      icon = CupertinoIcons.lock_fill;
      accentColor = AppColors.primary;
      tintColor = AppColors.primaryTint;
    }

    return CommonCard(
      padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 12.h),
      backgroundColor: tintColor.withValues(alpha: 0.45),
      borderColor: accentColor.withValues(alpha: 0.35),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 34.w,
            height: 34.w,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            ),
            child: Icon(icon, size: 18.sp, color: accentColor),
          ),
          SizedBox(width: 11.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusPill,
                    ),
                  ),
                  child: CommonText(
                    badgeLabel,
                    fontSize: 9.5.sp,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                    maxLines: 1,
                  ),
                ),
                SizedBox(height: 5.h),
                CommonText(
                  headline,
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  maxLines: 1,
                ),
                SizedBox(height: 3.h),
                CommonText(
                  subtitle,
                  fontSize: 11.sp,
                  color: AppColors.textSecondary,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivePlanBanner extends StatelessWidget {
  const _ActivePlanBanner({
    required this.planLabel,
    this.expiresAt,
  });

  final String planLabel;
  final DateTime? expiresAt;

  @override
  Widget build(BuildContext context) {
    final expiryText = PaywallPlanHelper.formatExpiryDateTime(expiresAt);
    final remainingText = PaywallPlanHelper.formatRemainingLabel(expiresAt);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: AppColors.successTint,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            CupertinoIcons.checkmark_seal_fill,
            size: 15.sp,
            color: AppColors.success,
          ),
          SizedBox(width: 7.w),
          Expanded(
            child: CommonText(
              expiryText.isNotEmpty
                  ? 'Active: $planLabel • Expires $expiryText'
                  : 'Active: $planLabel',
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              maxLines: 1,
            ),
          ),
          if (remainingText.isNotEmpty) ...<Widget>[
            SizedBox(width: 6.w),
            CommonText(
              remainingText,
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.success,
              maxLines: 1,
            ),
          ],
        ],
      ),
    );
  }
}
