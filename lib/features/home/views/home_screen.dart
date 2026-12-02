import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../common/widgets/common_svg_icon.dart';
import '../../../core/constants/asset_constants.dart';
import '../../settings/views/settings_screen.dart';
import '../controllers/home_controller.dart';
import 'widgets/home_tab_view.dart';

/// Root two-tab navigation shell using Flutter's built-in TabBar & TabBarView
/// with back-button handling: Settings -> Home -> exit app.
class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => PopScope(
        canPop: controller.currentTabIndex.value == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            controller.switchToHomeTab();
          }
        },
        child: const _HomeTabScaffold(),
      ),
    );
  }
}

class _HomeTabScaffold extends GetView<HomeController> {
  const _HomeTabScaffold();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TabBarView(
        controller: controller.tabController,
        children: const <Widget>[
          HomeTabView(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: const Color(0xFF6D28D9).withValues(alpha: 0.06),
              blurRadius: 20.r,
              offset: Offset(0, -4.h),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(top: 4.h, bottom: 2.h),
            child: Obx(() {
              final selectedIndex = controller.currentTabIndex.value;
              final isHomeSelected = selectedIndex == 0;
              final isSettingsSelected = selectedIndex == 1;

              return TabBar(
                controller: controller.tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicator: const BoxDecoration(),
                dividerColor: Colors.transparent,
                splashFactory: NoSplash.splashFactory,
                overlayColor: const WidgetStatePropertyAll<Color>(
                  Colors.transparent,
                ),
                labelStyle: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w400,
                ),
                tabs: <Tab>[
                  Tab(
                    icon: CommonSvgIcon(
                      isHomeSelected
                          ? AssetConstants.icHomeSelected
                          : AssetConstants.icHomeUnselected,
                      size: 22.sp,
                      color: isHomeSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    text: 'Home',
                  ),
                  Tab(
                    icon: CommonSvgIcon(
                      isSettingsSelected
                          ? AssetConstants.icSettingSelected
                          : AssetConstants.icSettingUnselected,
                      size: 22.sp,
                      color: isSettingsSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    text: 'Settings',
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}
