import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_bottom_sheet.dart';
import '../../../../common/widgets/common_button.dart';
import '../../../../common/widgets/common_svg_icon.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../data/models/medical_report_model.dart';

/// Confirmation bottom sheet shown before permanently deleting a saved report
/// or medicine scan from device history.
class DeleteReportBottomSheet extends StatelessWidget {
  const DeleteReportBottomSheet({
    super.key,
    required this.report,
    required this.onConfirmDelete,
    this.onCancel,
  });

  final MedicalReportModel report;
  final VoidCallback onConfirmDelete;
  final VoidCallback? onCancel;

  static Future<bool?> show(MedicalReportModel report) {
    return CommonBottomSheet.show<bool>(
      child: Builder(
        builder: (BuildContext context) => DeleteReportBottomSheet(
          report: report,
          onCancel: () => Navigator.of(context).pop(false),
          onConfirmDelete: () => Navigator.of(context).pop(true),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 58.w,
          height: 58.w,
          decoration: const BoxDecoration(
            color: AppColors.errorTint,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: CommonSvgIcon(
              AssetConstants.icDelete,
              size: 26.sp,
              color: AppColors.error,
            ),
          ),
        ),
        SizedBox(height: 14.h),
        CommonText(
          'Delete Saved Report?',
          fontSize: 17.sp,
          fontWeight: FontWeight.w700,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 8.h),
        CommonText(
          'This will permanently remove this record from your offline report history on this device.',
          fontSize: 12.5.sp,
          color: AppColors.textSecondary,
          textAlign: TextAlign.center,
          height: 1.45,
        ),
        SizedBox(height: 16.h),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: report.hasRiskAlerts
                      ? AppColors.errorTint
                      : AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Center(
                  child: CommonSvgIcon(
                    report.hasRiskAlerts
                        ? AssetConstants.icRiskAlert
                        : AssetConstants.icReport,
                    size: 18.sp,
                    color: report.hasRiskAlerts
                        ? AppColors.error
                        : AppColors.primary,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CommonText(
                      report.displayTitle,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    CommonText(
                      '${report.documentType.label} • ${report.formattedCreatedAt}',
                      fontSize: 11.sp,
                      color: AppColors.textSecondary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 18.h),
        Row(
          children: <Widget>[
            Expanded(
              child: CommonButton(
                title: 'Cancel',
                variant: CommonButtonVariant.secondary,
                height: 46.h,
                fontSize: 14.sp,
                onPressed:
                    onCancel ?? () => Navigator.of(context).maybePop(false),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: SizedBox(
                height: 46.h,
                child: ElevatedButton(
                  onPressed: onConfirmDelete,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: AppColors.surface,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusPill,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      CommonSvgIcon(
                        AssetConstants.icDelete,
                        size: 17.sp,
                        color: AppColors.surface,
                      ),
                      SizedBox(width: 6.w),
                      CommonText(
                        'Delete',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.surface,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
