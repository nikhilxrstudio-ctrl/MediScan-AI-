import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_button.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';

class HomeActionSection extends StatelessWidget {
  const HomeActionSection({
    super.key,
    required this.onUploadTap,
    required this.onHistoryTap,
    this.onScanMedicineTap,
  });

  final VoidCallback onUploadTap;
  final VoidCallback onHistoryTap;
  final VoidCallback? onScanMedicineTap;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      padding: EdgeInsets.all(18.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  CupertinoIcons.sparkles,
                  size: 12.sp,
                  color: AppColors.primary,
                ),
                SizedBox(width: 6.w),
                CommonText(
                  'AI Medical Assistant',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          CommonText(
            'Analyze Reports & Medicines',
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          SizedBox(height: 6.h),
          CommonText(
            'Upload a prescription/lab report, or scan 2+ sides of a medicine pack for purpose, usage, area & side effects.',
            fontSize: 11.sp,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
          SizedBox(height: 16.h),
          Row(
            children: <Widget>[
              Expanded(
                child: CommonButton(
                  title: 'Upload Report',
                  svgIconPath: AssetConstants.icUploadMedia,
                  fontSize: 12.sp,
                  height: 42.h,
                  horizontalPadding: 10.w,
                  onPressed: onUploadTap,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: onScanMedicineTap != null
                    ? CommonButton(
                        title: 'Scan Medicine',
                        icon: CupertinoIcons.bandage,
                        fontSize: 12.sp,
                        height: 42.h,
                        horizontalPadding: 10.w,
                        onPressed: onScanMedicineTap,
                      )
                    : CommonButton(
                        title: 'View History',
                        svgIconPath: AssetConstants.icHistory,
                        fontSize: 12.sp,
                        height: 42.h,
                        horizontalPadding: 12.w,
                        variant: CommonButtonVariant.secondary,
                        onPressed: onHistoryTap,
                      ),
              ),
            ],
          ),
          if (onScanMedicineTap != null) ...<Widget>[
            SizedBox(height: 10.h),
            CommonButton(
              title: 'View History',
              svgIconPath: AssetConstants.icHistory,
              fontSize: 12.sp,
              height: 42.h,
              horizontalPadding: 12.w,
              variant: CommonButtonVariant.secondary,
              onPressed: onHistoryTap,
            ),
          ],
        ],
      ),
    );
  }
}
