import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_svg_icon.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../data/models/medical_report_model.dart';

class HistoryReportTile extends StatelessWidget {
  const HistoryReportTile({
    super.key,
    required this.report,
    required this.onTap,
    this.onDelete,
    this.showSummary = true,
  });

  final MedicalReportModel report;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final bool showSummary;

  @override
  Widget build(BuildContext context) {
    final hasRisk = report.hasRiskAlerts;

    return CommonCard(
      onTap: onTap,
      borderColor: hasRisk
          ? AppColors.error.withValues(alpha: 0.45)
          : AppColors.border,
      child: Row(
        children: <Widget>[
          Container(
            width: 42.w,
            height: 42.w,
            decoration: BoxDecoration(
              color: hasRisk ? AppColors.errorTint : AppColors.primaryTint,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            ),
            child: Center(
              child: CommonSvgIcon(
                hasRisk ? AssetConstants.icRiskAlert : AssetConstants.icReport,
                size: 20.sp,
                color: hasRisk ? AppColors.error : AppColors.primary,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CommonText(
                        report.displayTitle,
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w600,
                        maxLines: 1,
                      ),
                    ),
                    if (hasRisk) ...<Widget>[
                      SizedBox(width: 8.w),
                      _RiskBadge(label: report.riskBadgeLabel),
                    ],
                  ],
                ),
                SizedBox(height: 3.h),
                CommonText(
                  '${report.documentType.label} • ${report.formattedCreatedAt}',
                  fontSize: 10.5.sp,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                ),
                if (showSummary && report.summary.isNotEmpty) ...<Widget>[
                  SizedBox(height: 4.h),
                  CommonText(
                    report.summary,
                    fontSize: 11.sp,
                    color: AppColors.textSecondary,
                    maxLines: 2,
                  ),
                ],
              ],
            ),
          ),
          if (onDelete != null) ...<Widget>[
            SizedBox(width: 4.w),
            IconButton(
              onPressed: onDelete,
              icon: CommonSvgIcon(
                AssetConstants.icDelete,
                size: 19.sp,
                color: AppColors.error,
              ),
              tooltip: 'Delete report',
            ),
          ] else ...<Widget>[
            SizedBox(width: 8.w),
            Icon(
              CupertinoIcons.chevron_right,
              size: 18.sp,
              color: AppColors.textSecondary,
            ),
          ],
        ],
      ),
    );
  }
}

class _RiskBadge extends StatelessWidget {
  const _RiskBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.5.h),
      decoration: BoxDecoration(
        color: AppColors.errorTint,
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: CommonText(
        label,
        fontSize: 10.sp,
        fontWeight: FontWeight.w700,
        color: AppColors.error,
        maxLines: 1,
      ),
    );
  }
}
