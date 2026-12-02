import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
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
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: controller.loadRecentReports,
            child: ListView(
              controller: controller.scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppDimensions.lg,
                4.h,
                AppDimensions.lg,
                AppDimensions.lg,
              ),
              children: <Widget>[
                Obx(
                  () => CommonPageTitleHeader(
                    title: AppConstants.appName,
                    subtitle: AppConstants.appTagline,
                    isCollapsed: controller.showCollapsedTitle.value,
                  ),
                ),
                SizedBox(height: 18.h),
                HomeActionSection(
                  onUploadTap: controller.goToUpload,
                  onHistoryTap: controller.goToHistory,
                ),
                SizedBox(height: 22.h),
                Obx(
                  () => HomeRecentReportsSection(
                    status: controller.status.value,
                    reports: controller.recentReports.toList(growable: false),
                    errorMessage: controller.errorMessage.value,
                    onRetry: controller.loadRecentReports,
                    onViewAll: controller.goToHistory,
                    onReportTap: controller.openReport,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
