import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../common/widgets/common_bottom_sheet.dart';
import '../../../../common/widgets/common_button.dart';
import '../../../../common/widgets/common_svg_icon.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../data/models/medical_report_model.dart';
import '../../../history/views/widgets/history_report_tile.dart';

/// Bottom sheet shown when the user selects a document already analyzed in the
/// active output language, letting them open the saved report without re-scanning.
class DuplicateReportBottomSheet extends StatelessWidget {
  const DuplicateReportBottomSheet({
    super.key,
    required this.report,
    required this.languageLabel,
    required this.onViewReport,
  });

  final MedicalReportModel report;
  final String languageLabel;
  final VoidCallback onViewReport;

  static Future<void> show({
    required MedicalReportModel report,
    required String languageLabel,
    required VoidCallback onViewReport,
  }) {
    return CommonBottomSheet.show<void>(
      child: DuplicateReportBottomSheet(
        report: report,
        languageLabel: languageLabel,
        onViewReport: onViewReport,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 56.w,
          height: 56.w,
          decoration: const BoxDecoration(
            color: AppColors.primaryTint,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: CommonSvgIcon(
              AssetConstants.icReport,
              size: 26.sp,
              color: AppColors.primary,
            ),
          ),
        ),
        SizedBox(height: 12.h),
        CommonText(
          'Report Already Analyzed',
          fontSize: 15.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 6.h),
        CommonText(
          'This document was already scanned in $languageLabel. View the saved report without using AI again.',
          fontSize: 12.sp,
          color: AppColors.textSecondary,
          textAlign: TextAlign.center,
          height: 1.45,
        ),
        SizedBox(height: 14.h),
        HistoryReportTile(
          report: report,
          showSummary: false,
          onTap: () {
            Navigator.of(context).pop();
            onViewReport();
          },
        ),
        SizedBox(height: 16.h),
        CommonButton(
          title: 'View Saved Report',
          svgIconPath: AssetConstants.icReport,
          onPressed: () {
            Navigator.of(context).pop();
            onViewReport();
          },
        ),
        SizedBox(height: 8.h),
        CommonButton(
          title: 'Cancel',
          variant: CommonButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
