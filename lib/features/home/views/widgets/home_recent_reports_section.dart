import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../common/enums/app_status.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_empty_widget.dart';
import '../../../../common/widgets/common_error_widget.dart';
import '../../../../common/widgets/common_loader.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../data/models/medical_report_model.dart';
import '../../../history/views/widgets/history_report_tile.dart';

class HomeRecentReportsSection extends StatelessWidget {
  const HomeRecentReportsSection({
    super.key,
    required this.status,
    required this.reports,
    required this.errorMessage,
    required this.onRetry,
    required this.onViewAll,
    required this.onReportTap,
  });

  final AppStatus status;
  final List<MedicalReportModel> reports;
  final String errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onViewAll;
  final ValueChanged<MedicalReportModel> onReportTap;

  @override
  Widget build(BuildContext context) {
    final body = _buildBody();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            CommonText(
              'Recent Reports',
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            TextButton(
              onPressed: onViewAll,
              style: TextButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: CommonText(
                'See All',
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        if (status.isSuccess && reports.isNotEmpty)
          body
        else
          Expanded(child: body),
      ],
    );
  }

  Widget _buildBody() {
    switch (status) {
      case AppStatus.initial:
      case AppStatus.loading:
        return const CommonCard(
          child: CommonLoader(message: 'Loading recent reports...'),
        );
      case AppStatus.error:
        return CommonCard(
          child: CommonErrorWidget(
            title: 'Recent Reports Unavailable',
            message: errorMessage,
            onRetry: onRetry,
          ),
        );
      case AppStatus.empty:
        return const CommonCard(
          child: CommonEmptyWidget(
            title: 'No Recent Reports',
            message:
                'Analyzed prescriptions and lab reports will appear here automatically.',
            svgIconPath: AssetConstants.icReport,
          ),
        );
      case AppStatus.success:
        return Column(
          children: reports
              .map(
                (report) => Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: HistoryReportTile(
                    report: report,
                    showSummary: false,
                    onTap: () => onReportTap(report),
                  ),
                ),
              )
              .toList(growable: false),
        );
    }
  }
}
