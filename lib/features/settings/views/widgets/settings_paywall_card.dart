import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';

/// Displays the MediVault AI Pro membership option inside Settings and opens
/// the Paywall screen on tap.
class SettingsPaywallCard extends StatelessWidget {
  const SettingsPaywallCard({
    super.key,
    required this.isProActive,
    required this.activePlanLabel,
    required this.onTap,
  });

  final bool isProActive;
  final String activePlanLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeText = isProActive ? 'ACTIVE' : 'PRO';
    final badgeBg = isProActive ? AppColors.successTint : AppColors.primary;
    final badgeFg = isProActive ? AppColors.success : AppColors.surface;
    final subtitle = isProActive && activePlanLabel.isNotEmpty
        ? '$activePlanLabel active • Unlimited scans'
        : 'Unlock unlimited report & medicine scans';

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
          child: Row(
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
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Icon(
                  CupertinoIcons.sparkles,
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
                            'MediVault AI Pro',
                            fontSize: 13.5.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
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
        ),
      ],
    );
  }
}
