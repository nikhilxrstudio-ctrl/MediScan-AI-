import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../data/models/medical_report_model.dart';

class AnalysisSummaryCard extends StatelessWidget {
  const AnalysisSummaryCard({
    super.key,
    required this.report,
  });

  final MedicalReportModel report;

  @override
  Widget build(BuildContext context) {
    final summaryText = report.summary.trim().isNotEmpty
        ? report.summary
        : 'No summary was provided for this document.';

    return CommonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: CommonText(
                  report.documentType.label,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              CommonText(
                report.formattedCreatedAt,
                fontSize: 11.sp,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          SizedBox(height: 10.h),
          CommonText(
            '${report.documentType.label} Overview',
            fontSize: 14.5.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          SizedBox(height: 6.h),
          CommonText(
            summaryText,
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ],
      ),
    );
  }
}
