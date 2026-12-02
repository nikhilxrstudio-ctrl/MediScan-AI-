import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';
import 'analysis_detail_row.dart';

/// Reusable bulleted list section for findings, precautions, unclear items,
/// and doctor consultation questions.
class AnalysisListSection extends StatelessWidget {
  const AnalysisListSection({
    super.key,
    required this.title,
    required this.items,
    this.emptyMessage,
    this.accentColor = AppColors.textPrimary,
    this.backgroundColor = AppColors.surface,
  });

  final String title;
  final List<String> items;
  final String? emptyMessage;
  final Color accentColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && emptyMessage == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AnalysisSectionHeading(title: title),
        SizedBox(height: 8.h),
        CommonCard(
          backgroundColor: backgroundColor,
          child: items.isEmpty
              ? CommonText(
                  emptyMessage!,
                  fontSize: 12.sp,
                  color: AppColors.textSecondary,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List<Widget>.generate(items.length, (index) {
                    final isLast = index == items.length - 1;
                    return Padding(
                      padding: isLast
                          ? EdgeInsets.zero
                          : EdgeInsets.only(bottom: 8.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            margin: EdgeInsets.only(top: 6.h, right: 10.w),
                            width: 6.w,
                            height: 6.w,
                            decoration: BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: CommonText(
                              items[index],
                              fontSize: 12.5.sp,
                              color: AppColors.textPrimary,
                              height: 1.45,
                              style: const TextStyle(
                                leadingDistribution:
                                    TextLeadingDistribution.even,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
        ),
      ],
    );
  }
}
