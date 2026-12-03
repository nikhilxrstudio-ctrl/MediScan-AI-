import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/enums/notification_permission_state.dart';
import '../../../common/widgets/common_app_bar.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../../../common/widgets/notification_prompt_bottom_sheet.dart';
import '../controllers/settings_controller.dart';
import 'widgets/settings_daily_usage_card.dart';
import 'widgets/settings_history_section.dart';
import 'widgets/settings_language_card.dart';
import 'widgets/settings_notification_card.dart';
import 'widgets/settings_active_plan_card.dart';
import 'widgets/settings_paywall_card.dart';
import 'widgets/settings_update_card.dart';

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
            onRefresh: controller.refreshSettings,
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
                Obx(
                  () => CommonPageTitleHeader(
                    title: 'Settings',
                    subtitle: 'Manage report output language & saved history',
                    isCollapsed: controller.showCollapsedTitle.value,
                  ),
                ),
                SizedBox(height: 18.h),
                Obx(
                  () => SettingsPaywallCard(
                    isProActive: controller.isProActive,
                    activePlanLabel: controller.activeProPlanLabel,
                    activePlanPrice: controller.activeProPriceLabel,
                    activePlanExpiresAt: controller.activeProExpiresAt.value,
                    canUpgrade: controller.canUpgradeProPlan,
                    onTap: controller.openPaywall,
                  ),
                ),
                Obx(() {
                  if (!controller.isProActive) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: EdgeInsets.only(top: 12.h),
                    child: SettingsActivePlanCard(
                      activePlanLabel: controller.activeProPlanLabel,
                      onTap: controller.openActivePlan,
                    ),
                  );
                }),
                SizedBox(height: 16.h),
                Obx(
                  () => SettingsLanguageCard(
                    selectedLanguage: controller.selectedLanguage.value,
                    onLanguageSelected: controller.selectLanguage,
                  ),
                ),
                SizedBox(height: 16.h),
                Obx(
                  () => SettingsNotificationCard(
                    isAllowed: controller.isNotificationGranted,
                    permissionState: controller.notificationState.value,
                    isUpdating: controller.isUpdatingNotification.value,
                    onToggle: () => controller.handleNotificationToggle(
                      onShowAllowSheet: () =>
                          NotificationPromptBottomSheet.show(
                            onAllowPressed: controller
                                .requestNotificationPermissionFromSheet,
                            onOpenSettings:
                                controller.openNotificationDeviceSettings,
                            isPermanentlyDenied: () =>
                                controller.notificationState.value ==
                                NotificationPermissionUiState.permanentlyDenied,
                          ),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Obx(
                  () => SettingsDailyUsageCard(
                    quota: controller.dailyQuota.value,
                  ),
                ),
                SizedBox(height: 16.h),
                Obx(
                  () => SettingsUpdateCard(
                    installedVersionLabel:
                        controller.installedVersionLabel.value,
                    isChecking: controller.isCheckingUpdate.value,
                    hasChecked: controller.hasCheckedUpdate.value,
                    isUpdateAvailable: controller.isUpdateAvailable.value,
                    latestUpdate: controller.latestUpdate.value,
                    errorMessage: controller.updateErrorMessage.value,
                    onCheckForUpdates: () => controller.checkForUpdates(),
                    onPreviewUpdate: controller.openUpdatePreviewSheet,
                  ),
                ),
                SizedBox(height: 16.h),
                Obx(
                  () => SettingsHistorySection(
                    status: controller.reportsStatus.value,
                    reportCount: controller.reports.length,
                    onViewAll: controller.goToHistory,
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
