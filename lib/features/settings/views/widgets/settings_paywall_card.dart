import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../paywall/controllers/paywall_controller.dart';

/// Displays the MediVault AI subscription option inside Settings, including
/// active plan details, expiry timestamp, and upgrade entry point.
class SettingsPaywallCard extends StatelessWidget {
  const SettingsPaywallCard({
    super.key,
    required this.isProActive,
    required this.activePlanLabel,
    this.activePlanPrice = '',
    this.activePlanExpiresAt,
    this.canUpgrade = true,
    required this.onTap,
  });

  final bool isProActive;
  final String activePlanLabel;
  final String activePlanPrice;
  final DateTime? activePlanExpiresAt;
  final bool canUpgrade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeText = isProActive ? 'ACTIVE' : 'PRO';
    final badgeBg = isProActive ? AppColors.successTint : AppColors.primary;
    final badgeFg = isProActive ? AppColors.success : AppColors.surface;
    final titleText = isProActive && activePlanLabel.isNotEmpty
        ? activePlanLabel
        : 'MediVault AI Pro';
    final subtitle = isProActive
        ? (activePlanPrice.isNotEmpty
              ? '$activePlanPrice • ${canUpgrade ? 'Tap to upgrade plan' : 'Highest tier unlocked'}'
              : (canUpgrade ? 'Active • Tap to upgrade plan' : 'Highest tier unlocked'))
        : 'Unlock unlimited report & medicine scans';

    final expiryFormatted = PaywallPlanHelper.formatExpiryDateTime(
      activePlanExpiresAt,
    );
    final remainingLabel = PaywallPlanHelper.formatRemainingLabel(
      activePlanExpiresAt,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CommonText(
          'Subscription',
          fontSize: 12.5.sp,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 8.h),
        CommonCard(
          onTap: onTap,
          backgroundColor: isProActive
              ? AppColors.surface
              : AppColors.secondaryTint,
          borderColor: AppColors.primary.withValues(alpha: 0.28),
          padding: EdgeInsets.symmetric(
            horizontal: AppDimensions.md,
            vertical: 13.h,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[AppColors.primary, AppColors.secondary],
                      ),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                    ),
                    child: Icon(
                      isProActive
                          ? CupertinoIcons.checkmark_seal_fill
                          : CupertinoIcons.sparkles,
                      size: 20.sp,
                      color: AppColors.surface,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: CommonText(
                                titleText,
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                maxLines: 1,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 7.w,
                                vertical: 2.h,
                              ),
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
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 2.h),
                        CommonText(
                          subtitle,
                          fontSize: 12.sp,
                          color: isProActive
                              ? AppColors.success
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 20.sp,
                    color: AppColors.primary,
                  ),
                ],
              ),
              if (isProActive && expiryFormatted.isNotEmpty) ...<Widget>[
                SizedBox(height: 11.h),
                Divider(
                  height: 1,
                  color: AppColors.border.withValues(alpha: 0.85),
                ),
                SizedBox(height: 10.h),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 7.5.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMd,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.calendar_today,
                        size: 14.sp,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 7.w),
                      Expanded(
                        child: CommonText(
                          'Expires: $expiryFormatted',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          maxLines: 1,
                        ),
                      ),
                      if (remainingLabel.isNotEmpty) ...<Widget>[
                        SizedBox(width: 6.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusPill,
                            ),
                          ),
                          child: CommonText(
                            remainingLabel,
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
