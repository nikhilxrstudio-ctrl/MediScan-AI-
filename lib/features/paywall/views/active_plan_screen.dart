import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/widgets/common_app_bar.dart';
import '../../../common/widgets/common_bottom_sheet.dart';
import '../../../common/widgets/common_button.dart';
import '../../../common/widgets/common_card.dart';
import '../../../common/widgets/common_text.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../controllers/active_plan_controller.dart';

/// Dedicated screen matching the app's collapsible header design, showing
/// active plan metadata, billing cycle progress, account billing info,
/// upgrade entry point, and Stripe cancellation.
class ActivePlanScreen extends GetView<ActivePlanController> {
  const ActivePlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonTopBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Obx(
            () => CommonCollapsibleAppBar(
              title: 'Current Plan',
              showBackButton: true,
              isCollapsed: controller.showCollapsedTitle.value,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: <Widget>[
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: controller.syncLiveSubscriptionDetails,
                  child: SingleChildScrollView(
                    controller: controller.scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      AppDimensions.lg,
                      0,
                      AppDimensions.lg,
                      10.h,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Obx(
                          () => CommonPageTitleHeader(
                            title: 'Current Plan',
                            subtitle:
                                'Manage your active plan & billing dates',
                            titleFontSize: 20.sp,
                            subtitleFontSize: 11.sp,
                            isCollapsed: controller.showCollapsedTitle.value,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Obx(() {
                          final planName = controller.planName;
                          final priceLabel = controller.priceLabel;
                          final startText = controller.formattedStartDate;
                          final endText = controller.formattedEndDate;
                          final remainingText = controller.remainingLabel;
                          final cycleSummary = controller.cycleDaysSummary;
                          final progress = controller.cycleProgress;
                          final isActive = controller.isProActive;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              CommonCard(
                                padding: EdgeInsets.all(11.w),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 8.w,
                                            vertical: 2.5.h,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isActive
                                                ? AppColors.successTint
                                                : AppColors.errorTint,
                                            borderRadius: BorderRadius.circular(
                                              AppDimensions.radiusPill,
                                            ),
                                            border: Border.all(
                                              color:
                                                  (isActive
                                                          ? AppColors.success
                                                          : AppColors.error)
                                                      .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Icon(
                                                isActive
                                                    ? CupertinoIcons
                                                          .checkmark_seal_fill
                                                    : CupertinoIcons
                                                          .xmark_seal_fill,
                                                size: 11.sp,
                                                color: isActive
                                                    ? AppColors.success
                                                    : AppColors.error,
                                              ),
                                              SizedBox(width: 4.w),
                                              CommonText(
                                                isActive
                                                    ? 'ACTIVE'
                                                    : 'CANCELED',
                                                fontSize: 9.5.sp,
                                                fontWeight: FontWeight.w700,
                                                color: isActive
                                                    ? AppColors.success
                                                    : AppColors.error,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Spacer(),
                                        if (priceLabel.isNotEmpty)
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 8.w,
                                              vertical: 2.5.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryTint,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppDimensions.radiusPill,
                                                  ),
                                            ),
                                            child: CommonText(
                                              priceLabel,
                                              fontSize: 10.sp,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                      ],
                                    ),
                                    SizedBox(height: 8.h),
                                    CommonText(
                                      'Plan Name',
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                    SizedBox(height: 2.h),
                                    CommonText(
                                      planName,
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                      maxLines: 1,
                                    ),
                                    SizedBox(height: 8.h),
                                    Divider(
                                      color: AppColors.border,
                                      height: 1.h,
                                    ),
                                    SizedBox(height: 8.h),
                                    _PlanDateTile(
                                      icon: CupertinoIcons.calendar_today,
                                      label: 'Start Date & Time',
                                      value: startText.isNotEmpty
                                          ? startText
                                          : 'Unavailable',
                                    ),
                                    SizedBox(height: 7.h),
                                    _PlanDateTile(
                                      icon: CupertinoIcons.clock,
                                      label: 'End Date & Time',
                                      value: endText.isNotEmpty
                                          ? endText
                                          : 'Unavailable',
                                      trailingBadge: remainingText.isNotEmpty
                                          ? remainingText
                                          : null,
                                    ),
                                    if (cycleSummary.isNotEmpty) ...<Widget>[
                                      SizedBox(height: 8.h),
                                      Row(
                                        children: <Widget>[
                                          Expanded(
                                            child: CommonText(
                                              'Billing Cycle Progress',
                                              fontSize: 10.sp,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textSecondary,
                                              maxLines: 1,
                                            ),
                                          ),
                                          SizedBox(width: 8.w),
                                          CommonText(
                                            cycleSummary,
                                            fontSize: 10.sp,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                            maxLines: 1,
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 4.h),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          AppDimensions.radiusPill,
                                        ),
                                        child: LinearProgressIndicator(
                                          value: progress,
                                          minHeight: 5.h,
                                          backgroundColor: AppColors.primaryTint,
                                          valueColor:
                                              const AlwaysStoppedAnimation<Color>(
                                                AppColors.primary,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              SizedBox(height: 8.h),
                              _BillingDetailsCard(
                                customerEmail: controller.customerEmail.value,
                                billingSchedule: controller.billingScheduleLabel,
                                subscriptionId: controller.subscriptionId.value,
                              ),
                              if (controller.canUpgrade) ...<Widget>[
                                SizedBox(height: 8.h),
                                _UpgradeOptionCard(
                                  onTap: controller.openUpgradePaywall,
                                ),
                              ],
                              SizedBox(height: 8.h),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6.w),
                                child: CommonText(
                                  'Cancel anytime without fees. Your scans stay private on device.',
                                  fontSize: 9.5.sp,
                                  color: AppColors.textSecondary,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
              _buildBottomActions(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.lg,
        8.h,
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
        final isCanceling = controller.isCanceling.value;
        final isActive = controller.isProActive;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (isActive) ...<Widget>[
              SizedBox(
                height: 40.h,
                child: OutlinedButton(
                  onPressed: isCanceling
                      ? null
                      : () => _handleCancelTap(context),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.errorTint,
                    foregroundColor: AppColors.error,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    side: BorderSide(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusPill,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      if (isCanceling)
                        SizedBox(
                          width: 13.w,
                          height: 13.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.error,
                          ),
                        )
                      else
                        Icon(
                          CupertinoIcons.xmark_circle,
                          size: 13.5.sp,
                          color: AppColors.error,
                        ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: CommonText(
                          isCanceling ? 'Canceling Plan...' : 'Cancel Plan',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 10.h),
            ],
            CommonButton(
              title: 'Done',
              height: 42.h,
              fontSize: 12.5.sp,
              isEnabled: !isCanceling,
              onPressed: () => Get.back<void>(),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _handleCancelTap(BuildContext context) async {
    final confirmed = await CommonBottomSheet.show<bool>(
      title: 'Cancel Plan?',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 50.w,
            height: 50.w,
            decoration: const BoxDecoration(
              color: AppColors.errorTint,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                CupertinoIcons.exclamationmark_triangle_fill,
                size: 22.sp,
                color: AppColors.error,
              ),
            ),
          ),
          SizedBox(height: 12.h),
          CommonText(
            'Canceling stops future Stripe billing and ends your ${controller.planName} access immediately.',
            fontSize: 12.sp,
            color: AppColors.textSecondary,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16.h),
          Row(
            children: <Widget>[
              Expanded(
                child: CommonButton(
                  title: 'Keep Plan',
                  variant: CommonButtonVariant.secondary,
                  height: 40.h,
                  fontSize: 12.sp,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: SizedBox(
                  height: 40.h,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.surface,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusPill,
                        ),
                      ),
                    ),
                    child: CommonText(
                      'Confirm Cancel',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.surface,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    final canceled = await controller.cancelActivePlan();

    if (canceled) {
      Get.back<void>();
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('Your subscription has been canceled.'),
        ),
      );
    } else {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            controller.actionError.value ??
                'Could not cancel subscription. Please try again.',
          ),
        ),
      );
    }
  }
}

class _BillingDetailsCard extends StatelessWidget {
  const _BillingDetailsCard({
    required this.customerEmail,
    required this.billingSchedule,
    required this.subscriptionId,
  });

  final String customerEmail;
  final String billingSchedule;
  final String subscriptionId;

  String _maskSubscriptionId(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length <= 14) return trimmed;
    return '${trimmed.substring(0, 8)}...${trimmed.substring(trimmed.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CommonText(
            'Billing Details',
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          SizedBox(height: 7.h),
          _BillingDetailRow(
            icon: CupertinoIcons.mail,
            label: 'Account Email',
            value: customerEmail.isNotEmpty
                ? customerEmail
                : 'Verified Stripe Account',
          ),
          SizedBox(height: 6.h),
          _BillingDetailRow(
            icon: CupertinoIcons.repeat,
            label: 'Billing Schedule',
            value: billingSchedule,
          ),
          SizedBox(height: 6.h),
          _BillingDetailRow(
            icon: CupertinoIcons.shield_lefthalf_fill,
            label: 'Payment Gateway',
            value: subscriptionId.isNotEmpty
                ? 'Stripe • ${_maskSubscriptionId(subscriptionId)}'
                : 'Stripe Secure Billing',
          ),
        ],
      ),
    );
  }
}

class _BillingDetailRow extends StatelessWidget {
  const _BillingDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 12.5.sp, color: AppColors.primary),
        SizedBox(width: 7.w),
        CommonText(
          label,
          fontSize: 10.5.sp,
          color: AppColors.textSecondary,
          maxLines: 1,
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: CommonText(
            value,
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            textAlign: TextAlign.end,
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}

class _UpgradeOptionCard extends StatelessWidget {
  const _UpgradeOptionCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      onTap: onTap,
      backgroundColor: AppColors.secondaryTint,
      borderColor: AppColors.primary.withValues(alpha: 0.25),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      child: Row(
        children: <Widget>[
          Container(
            width: 28.w,
            height: 28.w,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
            child: Icon(
              CupertinoIcons.sparkles,
              size: 14.5.sp,
              color: AppColors.primary,
            ),
          ),
          SizedBox(width: 9.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CommonText(
                  'Upgrade to Yearly or Premium',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  maxLines: 1,
                ),
                SizedBox(height: 1.h),
                CommonText(
                  'Save up to 16% on annual billing anytime',
                  fontSize: 9.5.sp,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          SizedBox(width: 6.w),
          Icon(
            CupertinoIcons.chevron_right,
            size: 14.sp,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _PlanDateTile extends StatelessWidget {
  const _PlanDateTile({
    required this.icon,
    required this.label,
    required this.value,
    this.trailingBadge,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? trailingBadge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 28.w,
            height: 28.w,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
            child: Icon(icon, size: 13.5.sp, color: AppColors.primary),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CommonText(
                        label,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        maxLines: 1,
                      ),
                    ),
                    if (trailingBadge != null) ...<Widget>[
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 7.w,
                          vertical: 1.5.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusPill,
                          ),
                        ),
                        child: CommonText(
                          trailingBadge!,
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 1.5.h),
                CommonText(
                  value,
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
