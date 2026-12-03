import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/enums/app_status.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_svg_icon.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';

class SettingsHistorySection extends StatelessWidget {
  const SettingsHistorySection({
    super.key,
    required this.status,
    required this.reportCount,
    required this.onViewAll,
  });

  final AppStatus status;
  final int reportCount;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final subtitle = status.isLoading || status.isInitial
        ? 'Loading saved reports...'
        : reportCount == 0
        ? 'No saved reports yet'
        : '$reportCount saved ${reportCount == 1 ? 'report' : 'reports'}';

    final subtitleColor = reportCount > 0 && status.isSuccess
        ? AppColors.primary
        : AppColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CommonText(
          'Report History',
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 8.h),
        CommonCard(
          onTap: onViewAll,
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
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Center(
                  child: CommonSvgIcon(
                    AssetConstants.icHistory,
                    size: 20.sp,
                    color: AppColors.primary,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    CommonText(
                      'Analyzed Reports',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                    SizedBox(height: 2.h),
                    CommonText(
                      subtitle,
                      fontSize: 11.sp,
                      color: subtitleColor,
                      fontWeight: FontWeight.w500,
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
        ),
      ],
    );
  }
}
