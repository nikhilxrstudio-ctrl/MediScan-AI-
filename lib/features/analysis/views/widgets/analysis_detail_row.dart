import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../common/widgets/common_text.dart';

/// Displays a clearly differentiated label-value pair for analysis details.
class AnalysisDetailRow extends StatelessWidget {
  const AnalysisDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.labelColor = AppColors.textPrimary,
    this.valueColor = AppColors.textSecondary,
    this.isLast = false,
  });

  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: isLast ? EdgeInsets.zero : EdgeInsets.only(bottom: 6.h),
      child: Text.rich(
        TextSpan(
          children: <InlineSpan>[
            TextSpan(
              text: '$label: ',
              style: TextStyle(
                fontFamily: AppTextStyles.primaryFont,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: labelColor,
                height: 1.45,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                fontFamily: AppTextStyles.primaryFont,
                fontSize: 12.sp,
                fontWeight: FontWeight.w400,
                color: valueColor,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable section heading for the Analysis Result screen.
class AnalysisSectionHeading extends StatelessWidget {
  const AnalysisSectionHeading({
    super.key,
    required this.title,
    this.color = AppColors.textPrimary,
  });

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CommonText(
      title,
      fontSize: 12.5.sp,
      fontWeight: FontWeight.w700,
      color: color,
    );
  }
}
