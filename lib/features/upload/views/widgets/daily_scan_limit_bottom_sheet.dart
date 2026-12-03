import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/enums/upload_scan_mode.dart';
import '../../../../common/widgets/common_bottom_sheet.dart';
import '../../../../common/widgets/common_button.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../data/models/daily_usage_quota.dart';

/// Bottom sheet displayed when the user reaches today's scan quota for
/// Medical Reports (3/day) or Medicine Packs (5/day).
class DailyScanLimitBottomSheet extends StatelessWidget {
  const DailyScanLimitBottomSheet({
    super.key,
    required this.mode,
    required this.quota,
    this.onSwitchToOtherMode,
    this.onUpgrade,
  });

  final UploadScanMode mode;
  final DailyUsageQuota quota;
  final VoidCallback? onSwitchToOtherMode;
  final VoidCallback? onUpgrade;

  static Future<void> show({
    required UploadScanMode mode,
    required DailyUsageQuota quota,
    VoidCallback? onSwitchToOtherMode,
    VoidCallback? onUpgrade,
  }) {
    return CommonBottomSheet.show<void>(
      child: DailyScanLimitBottomSheet(
        mode: mode,
        quota: quota,
        onSwitchToOtherMode: onSwitchToOtherMode,
        onUpgrade: onUpgrade,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMedicine = mode == UploadScanMode.medicine;
    final resetCountdown = quota.formatTimeUntilReset();
    final otherHasRemaining = isMedicine
        ? !quota.hasReachedReportLimit
        : !quota.hasReachedMedicineLimit;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 58.w,
          height: 58.w,
          decoration: const BoxDecoration(
            color: AppColors.warningTint,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(
              CupertinoIcons.clock_fill,
              size: 27.sp,
              color: AppColors.warning,
            ),
          ),
        ),
        SizedBox(height: 14.h),
        CommonText(
          isMedicine
              ? 'Daily Medicine Limit Reached'
              : 'Daily Report Limit Reached',
          fontSize: 17.sp,
          fontWeight: FontWeight.w700,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 8.h),
        CommonText(
          isMedicine
              ? 'You have used all ${quota.medicineLimit} Medicine Pack scans allowed for today. Please try again after your next daily quota refresh.'
              : 'You have used all ${quota.reportLimit} Medical Report scans allowed for today. Please try again after your next daily quota refresh.',
          fontSize: 12.5.sp,
          color: AppColors.textSecondary,
          textAlign: TextAlign.center,
          height: 1.45,
        ),
        SizedBox(height: 16.h),
        Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _SheetQuotaBar(
                label: 'Medical Report Scans',
                used: quota.reportUsed,
                limit: quota.reportLimit,
                progress: quota.reportProgress,
                isReached: quota.hasReachedReportLimit,
              ),
              SizedBox(height: 10.h),
              _SheetQuotaBar(
                label: 'Medicine Pack Scans',
                used: quota.medicineUsed,
                limit: quota.medicineLimit,
                progress: quota.medicineProgress,
                isReached: quota.hasReachedMedicineLimit,
              ),
              SizedBox(height: 10.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    CupertinoIcons.refresh_circled_solid,
                    size: 14.sp,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: CommonText(
                      'Refreshes in $resetCountdown (12:00 AM daily)',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 18.h),
        if (onUpgrade != null) ...<Widget>[
          CommonButton(
            title: 'Upgrade for More Scans',
            icon: CupertinoIcons.sparkles,
            onPressed: () {
              Navigator.of(context).pop();
              onUpgrade!();
            },
          ),
          SizedBox(height: 10.h),
          CommonButton(
            title: 'Got It',
            variant: CommonButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ] else
          CommonButton(
            title: 'Got It',
            onPressed: () => Navigator.of(context).pop(),
          ),
        if (otherHasRemaining && onSwitchToOtherMode != null) ...<Widget>[
          SizedBox(height: 10.h),
          CommonButton(
            title: isMedicine
                ? 'Scan Medical Report (${quota.reportRemaining} left)'
                : 'Scan Medicine Pack (${quota.medicineRemaining} left)',
            variant: CommonButtonVariant.secondary,
            onPressed: () {
              Navigator.of(context).pop();
              onSwitchToOtherMode!();
            },
          ),
        ],
      ],
    );
  }
}

class _SheetQuotaBar extends StatelessWidget {
  const _SheetQuotaBar({
    required this.label,
    required this.used,
    required this.limit,
    required this.progress,
    required this.isReached,
  });

  final String label;
  final int used;
  final int limit;
  final double progress;
  final bool isReached;

  @override
  Widget build(BuildContext context) {
    final accent = isReached ? AppColors.error : AppColors.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            CommonText(
              label,
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
            ),
            CommonText(
              '$used / $limit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ],
        ),
        SizedBox(height: 5.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6.h,
            backgroundColor: AppColors.border,
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
        ),
      ],
    );
  }
}
