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
  const PaywallScreen({super.key});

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
                                  SizedBox(height: 12.h),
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
        CommonText(
          'Choose Plus or Premium, then pick Monthly or Yearly billing.',
          fontSize: 11.5.sp,
          color: AppColors.textSecondary,
          textAlign: TextAlign.center,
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
        final isProcessing = controller.isProcessing.value;
        final shortTierName = tier == PaywallTier.plus ? 'Plus' : 'Premium';
        final compactPeriod = cycle.periodSuffix.replaceAll(' ', '');
        final ctaTitle = isAlreadyActive
            ? '$shortTierName (${cycle.label}) Active'
            : 'Continue with $shortTierName • ${tier.priceFor(cycle)}$compactPeriod';

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CommonButton(
              title: ctaTitle,
              height: 46.h,
              fontSize: 13.sp,
              icon: isAlreadyActive
                  ? CupertinoIcons.checkmark_seal_fill
                  : CupertinoIcons.sparkles,
              isLoading: isProcessing,
              onPressed: isAlreadyActive
                  ? () => Get.back<void>()
                  : () => _handleSubscribeTap(context),
            ),
            SizedBox(height: 6.h),
            CommonText(
              'Cancel anytime • Offline health vault stays private on device',
              fontSize: 10.5.sp,
              color: AppColors.textSecondary,
              textAlign: TextAlign.center,
            ),
          ],
        );
      }),
    );
  }

  Future<void> _handleSubscribeTap(BuildContext context) async {
    final tier = controller.selectedTier.value;
    final cycle = controller.selectedCycle.value;

    await StripeCheckoutSheet.show(
      tier: tier,
      cycle: cycle,
      initialName: controller.savedCustomerName.value,
      initialEmail: controller.savedCustomerEmail.value,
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
    required this.onTap,
  });

  final PaywallTier tier;
  final PaywallBillingCycle cycle;
  final bool isSelected;
  final bool isCurrentPlan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeText = isCurrentPlan
        ? 'Active'
        : (cycle.discountTag ?? 'Flexible');
    final badgeBg = isCurrentPlan
        ? AppColors.successTint
        : isSelected
        ? AppColors.primary
        : AppColors.primaryTint;
    final badgeFg = isCurrentPlan
        ? AppColors.success
        : isSelected
        ? AppColors.surface
        : AppColors.primary;

    return CommonCard(
      onTap: onTap,
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 11.h),
      backgroundColor: isSelected ? AppColors.secondaryTint : AppColors.surface,
      borderColor: isSelected
          ? AppColors.primary
          : AppColors.border.withValues(alpha: 0.95),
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
                isSelected
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
                size: 18.sp,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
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
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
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
    );
  }
}
