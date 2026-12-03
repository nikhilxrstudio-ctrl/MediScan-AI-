import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';

/// Compact Settings tile showing only title and subtext, navigating to the
/// dedicated Current Plan screen.
class SettingsActivePlanCard extends StatelessWidget {
  const SettingsActivePlanCard({
    super.key,
    required this.activePlanLabel,
    required this.onTap,
  });

  final String activePlanLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = activePlanLabel.trim().isNotEmpty
        ? activePlanLabel.trim()
        : 'View billing dates & manage plan';

    return CommonCard(
      onTap: onTap,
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
              color: AppColors.successTint,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            ),
            child: Icon(
              CupertinoIcons.doc_text_search,
              size: 19.sp,
              color: AppColors.success,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                CommonText(
                  'Current Plan Details',
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  maxLines: 1,
                ),
                SizedBox(height: 2.h),
                CommonText(
                  subtitle,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.success,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          Icon(
            CupertinoIcons.chevron_right,
            size: 20.sp,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
