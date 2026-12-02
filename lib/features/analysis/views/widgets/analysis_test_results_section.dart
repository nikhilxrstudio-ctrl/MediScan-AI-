import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../data/models/test_result_model.dart';
import 'analysis_detail_row.dart';

class AnalysisTestResultsSection extends StatelessWidget {
  const AnalysisTestResultsSection({
    super.key,
    required this.testResults,
  });

  final List<TestResultModel> testResults;

  @override
  Widget build(BuildContext context) {
    if (testResults.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AnalysisSectionHeading(title: 'Test Results'),
        SizedBox(height: 8.h),
        ...testResults.map(_buildResultCard),
      ],
    );
  }

  Widget _buildResultCard(TestResultModel result) {
    final isAbnormal = result.isAbnormal;
    final valueDisplay = result.unit != null && result.unit!.isNotEmpty
        ? '${result.value} ${result.unit}'
        : result.value;
    final detailRows =
        <({String label, String value, Color labelColor, Color valueColor})>[
          if (result.referenceRange != null &&
              result.referenceRange!.isNotEmpty)
            (
              label: 'Reference',
              value: result.referenceRange!,
              labelColor: AppColors.textPrimary,
              valueColor: AppColors.textSecondary,
            ),
          if (result.status != null && result.status!.isNotEmpty)
            (
              label: 'Status',
              value: result.status!,
              labelColor: isAbnormal ? AppColors.error : AppColors.textPrimary,
              valueColor: isAbnormal ? AppColors.error : AppColors.secondary,
            ),
          if (result.notes != null && result.notes!.isNotEmpty)
            (
              label: 'Notes',
              value: result.notes!,
              labelColor: AppColors.textPrimary,
              valueColor: AppColors.textSecondary,
            ),
        ];

    return CommonCard(
      margin: EdgeInsets.only(bottom: 10.h),
      backgroundColor: isAbnormal ? AppColors.errorTint : AppColors.surface,
      borderColor: isAbnormal
          ? AppColors.error.withValues(alpha: 0.5)
          : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: CommonText(
                  result.testName,
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w700,
                  color: isAbnormal ? AppColors.error : AppColors.textPrimary,
                ),
              ),
              CommonText(
                valueDisplay,
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: isAbnormal ? AppColors.error : AppColors.primary,
              ),
            ],
          ),
          if (detailRows.isNotEmpty) ...<Widget>[
            SizedBox(height: 6.h),
            ...List<Widget>.generate(detailRows.length, (index) {
              final row = detailRows[index];
              return AnalysisDetailRow(
                label: row.label,
                value: row.value,
                labelColor: row.labelColor,
                valueColor: row.valueColor,
                isLast: index == detailRows.length - 1,
              );
            }),
          ],
        ],
      ),
    );
  }
}
