import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../data/models/daily_usage_quota.dart';

/// Displays daily scan counts and live progress bars separately for Medical
/// Reports and Medicine Packs, scaling dynamically with the user's active plan.
class SettingsDailyUsageCard extends StatelessWidget {
  const SettingsDailyUsageCard({
    super.key,
    required this.quota,
  });

  final DailyUsageQuota quota;

  @override
  Widget build(BuildContext context) {
    final footerText = quota.isUnlimited
        ? 'Unlimited daily scans active with MediVault Premium'
        : 'Resets daily at 12:00 AM • Refreshes in ${quota.formatTimeUntilReset()}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CommonText(
          'Daily Scan Limits',
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 8.h),
        CommonCard(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _QuotaProgressRow(
                icon: CupertinoIcons.doc_text_fill,
                title: 'Medical Report Scans',
                used: quota.reportUsed,
                limit: quota.reportLimit,
                remaining: quota.reportRemaining,
                progress: quota.reportProgress,
                isReached: quota.hasReachedReportLimit,
                isUnlimited: quota.isUnlimited,
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                child: Divider(
                  height: 1,
                  color: AppColors.border.withValues(alpha: 0.85),
                ),
              ),
              _QuotaProgressRow(
                icon: CupertinoIcons.bandage_fill,
                title: 'Medicine Pack Scans',
                used: quota.medicineUsed,
                limit: quota.medicineLimit,
                remaining: quota.medicineRemaining,
                progress: quota.medicineProgress,
                isReached: quota.hasReachedMedicineLimit,
                isUnlimited: quota.isUnlimited,
              ),
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: (quota.isUnlimited
                          ? AppColors.successTint
                          : AppColors.primaryTint)
                      .withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      quota.isUnlimited
                          ? CupertinoIcons.checkmark_seal_fill
                          : CupertinoIcons.clock,
                      size: 14.sp,
                      color: quota.isUnlimited
                          ? AppColors.success
                          : AppColors.primary,
                    ),
                    SizedBox(width: 7.w),
                    Expanded(
                      child: CommonText(
                        footerText,
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w500,
                        color: quota.isUnlimited
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuotaProgressRow extends StatelessWidget {
  const _QuotaProgressRow({
    required this.icon,
    required this.title,
    required this.used,
    required this.limit,
    required this.remaining,
    required this.progress,
    required this.isReached,
    required this.isUnlimited,
  });

  final IconData icon;
  final String title;
  final int used;
  final int limit;
  final int remaining;
  final double progress;
  final bool isReached;
  final bool isUnlimited;

  @override
  Widget build(BuildContext context) {
    final accent = isUnlimited
        ? AppColors.success
        : (isReached ? AppColors.error : AppColors.primary);
    final badgeBg = isUnlimited
        ? AppColors.successTint
        : (isReached ? AppColors.errorTint : AppColors.primaryTint);
    final badgeText = isUnlimited
        ? 'Unlimited'
        : (isReached ? 'Limit reached' : '$remaining left');
    final usedLabel = isUnlimited
        ? '$used used today • Unlimited'
        : '$used of $limit used today';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 34.w,
              height: 34.w,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: Center(
                child: Icon(icon, size: 17.sp, color: accent),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CommonText(
                    title,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                  ),
                  SizedBox(height: 1.h),
                  CommonText(
                    usedLabel,
                    fontSize: 10.5.sp,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: CommonText(
                badgeText,
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ],
        ),
        SizedBox(height: 9.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 7.h,
            backgroundColor: AppColors.border.withValues(alpha: 0.75),
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
        ),
      ],
    );
  }
}
