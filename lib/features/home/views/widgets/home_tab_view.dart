import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/enums/app_status.dart';
import '../../../../common/widgets/common_app_bar.dart';
import '../../../../common/widgets/common_top_backdrop.dart';
import '../../../../core/constants/app_constants.dart';
import '../../controllers/home_controller.dart';
import 'home_action_section.dart';
import 'home_recent_reports_section.dart';

class HomeTabView extends GetView<HomeController> {
  const HomeTabView({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonTopBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Obx(
            () => CommonCollapsibleAppBar(
              title: AppConstants.appName,
              isCollapsed: controller.showCollapsedTitle.value,
              isStylishTitle: true,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Obx(() {
            final status = controller.status.value;
            final hasReports =
                status.isSuccess && controller.recentReports.isNotEmpty;
            final recentSection = HomeRecentReportsSection(
              status: status,
              reports: controller.recentReports.toList(growable: false),
              errorMessage: controller.errorMessage.value,
              onRetry: controller.loadRecentReports,
              onViewAll: controller.goToHistory,
              onReportTap: controller.openReport,
            );

            final scrollView = CustomScrollView(
              controller: controller.scrollController,
              physics: hasReports
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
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
                        CommonPageTitleHeader(
                          title: AppConstants.appName,
                          subtitle: AppConstants.appTagline,
                          titleFontSize: 21.sp,
                          subtitleFontSize: 11.sp,
                          isCollapsed: controller.showCollapsedTitle.value,
                        ),
                        SizedBox(height: 18.h),
                        HomeActionSection(
                          onUploadTap: controller.goToUpload,
                          onScanMedicineTap: controller.goToMedicineScan,
                          onHistoryTap: controller.goToHistory,
                        ),
                        SizedBox(height: 22.h),
                        if (hasReports)
                          recentSection
                        else
                          Expanded(child: recentSection),
                      ],
                    ),
                  ),
                ),
              ],
            );

            if (!hasReports) {
              return scrollView;
            }

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: controller.loadRecentReports,
              child: scrollView,
            );
          }),
        ),
      ),
    );
  }
}
