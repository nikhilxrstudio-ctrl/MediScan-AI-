import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/enums/app_status.dart';
import '../../../common/widgets/common_app_bar.dart';
import '../../../common/widgets/common_empty_widget.dart';
import '../../../common/widgets/common_error_widget.dart';
import '../../../common/widgets/common_loader.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../../../core/constants/asset_constants.dart';
import '../../../data/models/medical_report_model.dart';
import '../controllers/history_controller.dart';
import 'widgets/delete_report_bottom_sheet.dart';
import 'widgets/history_report_tile.dart';

class HistoryScreen extends GetView<HistoryController> {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonTopBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Obx(
            () => CommonCollapsibleAppBar(
              title: 'Report History',
              showBackButton: true,
              isCollapsed: controller.showCollapsedTitle.value,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Obx(() {
            final status = controller.status.value;
            final header = CommonPageTitleHeader(
              title: 'Report History',
              subtitle: 'Saved medical reports on this device',
              isCollapsed: controller.showCollapsedTitle.value,
            );

            if (status.isSuccess) {
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: controller.loadReports,
                child: ListView(
                  controller: controller.scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    AppDimensions.lg,
                    4.h,
                    AppDimensions.lg,
                    20.h,
                  ),
                  children: <Widget>[
                    header,
                    SizedBox(height: 18.h),
                    ...controller.reports.map(
                      (report) => Padding(
                        padding: EdgeInsets.only(bottom: 10.h),
                        child: HistoryReportTile(
                          report: report,
                          onTap: () => controller.openReport(report),
                          onDelete: () => _confirmAndDeleteReport(report),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            final stateWidget = switch (status) {
              AppStatus.initial || AppStatus.loading => const CommonLoader(
                message: 'Loading report history...',
              ),
              AppStatus.error => CommonErrorWidget(
                message: controller.errorMessage.value,
                onRetry: controller.loadReports,
              ),
              AppStatus.empty || AppStatus.success => CommonEmptyWidget(
                title: 'No Reports Yet',
                message:
                    'Your previously analyzed prescriptions and lab reports will appear here.',
                svgIconPath: AssetConstants.icHistory,
                actionTitle: 'Upload Report',
                onAction: controller.goToUpload,
              ),
            };

            return CustomScrollView(
              controller: controller.scrollController,
              physics: const NeverScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppDimensions.lg,
                      4.h,
                      AppDimensions.lg,
                      20.h,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        header,
                        SizedBox(height: 18.h),
                        Expanded(child: stateWidget),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Future<void> _confirmAndDeleteReport(MedicalReportModel report) async {
    final confirmed = await DeleteReportBottomSheet.show(report);
    if (confirmed == true) {
      await controller.deleteReport(report.id);
    }
  }
}
