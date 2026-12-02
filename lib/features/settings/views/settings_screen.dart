import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/widgets/common_app_bar.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../controllers/settings_controller.dart';
import 'widgets/settings_history_section.dart';
import 'widgets/settings_language_card.dart';

class SettingsScreen extends GetView<SettingsController> {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonTopBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Obx(
            () => CommonCollapsibleAppBar(
              title: 'Settings',
              isCollapsed: controller.showCollapsedTitle.value,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: controller.loadReports,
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
                    title: 'Settings',
                    subtitle: 'Manage report output language & saved history',
                    isCollapsed: controller.showCollapsedTitle.value,
                  ),
                ),
                SizedBox(height: 18.h),
                Obx(
                  () => SettingsLanguageCard(
                    selectedLanguage: controller.selectedLanguage.value,
                    onLanguageSelected: controller.selectLanguage,
                  ),
                ),
                SizedBox(height: 22.h),
                Obx(
                  () => SettingsHistorySection(
                    status: controller.reportsStatus.value,
                    reports: controller.reports.toList(growable: false),
                    onViewAll: controller.goToHistory,
                    onReportTap: controller.openReport,
                    onDeleteReport: controller.deleteReport,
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
