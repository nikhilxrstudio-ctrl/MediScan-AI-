import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/widgets/common_annotated_region.dart';
import '../../../common/widgets/common_button.dart';
import '../../../common/widgets/common_card.dart';
import '../../../common/widgets/common_svg_icon.dart';
import '../../../common/widgets/common_text.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../../../core/constants/asset_constants.dart';
import '../controllers/notification_permission_controller.dart';

class NotificationPermissionScreen
    extends GetView<NotificationPermissionController> {
  const NotificationPermissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonAnnotatedRegion(
      child: CommonTopBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: EdgeInsets.all(AppDimensions.lg),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - AppDimensions.lg * 2)
                        .clamp(0.0, double.infinity),
                  ),
                  child: Obx(() {
                    final state = controller.uiState.value;
                    final isBusy = controller.isProcessing.value;
                    final config = _resolvePresentation(state);

                    return Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed:
                                isBusy ? null : controller.completeOnboarding,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 4.h,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: CommonText(
                              'Skip',
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.h),
                          child: CommonCard(
                            padding: EdgeInsets.all(AppDimensions.xl),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Container(
                                  width: 72.w,
                                  height: 72.w,
                                  decoration: BoxDecoration(
                                    color: config.badgeBgColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: config.accentColor.withValues(
                                        alpha: 0.22,
                                      ),
                                      width: 1,
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      config.heroIcon,
                                      size: 34.sp,
                                      color: config.accentColor,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 18.h),
                                CommonText(
                                  config.title,
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  isStylish: true,
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 8.h),
                                CommonText(
                                  config.description,
                                  fontSize: 12.5.sp,
                                  color: AppColors.textSecondary,
                                  textAlign: TextAlign.center,
                                  height: 1.45,
                                ),
                                SizedBox(height: 18.h),
                                _NotificationBenefitsBox(state: state),
                                if (config.statusBannerText != null) ...<Widget>[
                                  SizedBox(height: 14.h),
                                  Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12.w,
                                      vertical: 10.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: config.statusBannerBgColor,
                                      borderRadius: BorderRadius.circular(
                                        AppDimensions.radiusMd,
                                      ),
                                      border: Border.all(
                                        color: config.accentColor.withValues(
                                          alpha: 0.3,
                                        ),
                                        width: 0.9,
                                      ),
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Icon(
                                          config.statusBannerIcon,
                                          size: 16.sp,
                                          color: config.accentColor,
                                        ),
                                        SizedBox(width: 8.w),
                                        Expanded(
                                          child: CommonText(
                                            config.statusBannerText!,
                                            fontSize: 11.5.sp,
                                            color: config.accentColor,
                                            fontWeight: FontWeight.w500,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                SizedBox(height: 20.h),
                                CommonButton(
                                  title: config.primaryButtonTitle,
                                  icon: config.primaryButtonIcon,
                                  isLoading: isBusy,
                                  onPressed: controller.handlePrimaryAction,
                                ),
                                if (state !=
                                    NotificationPermissionUiState.granted) ...<Widget>[
                                  SizedBox(height: 10.h),
                                  CommonButton(
                                    title: config.secondaryButtonTitle,
                                    variant: CommonButtonVariant.secondary,
                                    isEnabled: !isBusy,
                                    onPressed: controller.completeOnboarding,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 8.h),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  _PermissionCardPresentation _resolvePresentation(
    NotificationPermissionUiState state,
  ) {
    switch (state) {
      case NotificationPermissionUiState.prompt:
        return const _PermissionCardPresentation(
          heroIcon: CupertinoIcons.bell_fill,
          accentColor: AppColors.primary,
          badgeBgColor: AppColors.primaryTint,
          title: 'Stay Updated on Reports',
          description:
              'Allow notifications so MediVault AI can alert you right when your medical scan finishes or risks are found.',
          primaryButtonTitle: 'Allow Notifications',
          primaryButtonIcon: CupertinoIcons.bell,
          secondaryButtonTitle: 'Not Now',
        );
      case NotificationPermissionUiState.granted:
        return const _PermissionCardPresentation(
          heroIcon: CupertinoIcons.checkmark_seal_fill,
          accentColor: AppColors.success,
          badgeBgColor: AppColors.successTint,
          title: 'Notifications Enabled',
          description:
              'You are all set to receive report completion updates and high-risk medicine alerts.',
          statusBannerText: 'Notification permission is active for MediVault AI.',
          statusBannerIcon: CupertinoIcons.checkmark_circle_fill,
          statusBannerBgColor: AppColors.successTint,
          primaryButtonTitle: 'Continue to Home',
          primaryButtonIcon: CupertinoIcons.arrow_right,
          secondaryButtonTitle: 'Skip',
        );
      case NotificationPermissionUiState.denied:
        return const _PermissionCardPresentation(
          heroIcon: CupertinoIcons.bell_slash,
          accentColor: AppColors.warning,
          badgeBgColor: AppColors.warningTint,
          title: 'Notifications Not Allowed',
          description:
              'Without notification permission, background scan completion alerts cannot be displayed.',
          statusBannerText:
              'Permission was denied. Tap Try Again to allow notifications or continue anyway.',
          statusBannerIcon: CupertinoIcons.exclamationmark_circle,
          statusBannerBgColor: AppColors.warningTint,
          primaryButtonTitle: 'Try Again',
          primaryButtonIcon: CupertinoIcons.refresh,
          secondaryButtonTitle: 'Continue Without Notifications',
        );
      case NotificationPermissionUiState.permanentlyDenied:
        return const _PermissionCardPresentation(
          heroIcon: CupertinoIcons.bell_slash_fill,
          accentColor: AppColors.error,
          badgeBgColor: AppColors.errorTint,
          title: 'Permission Disabled in Settings',
          description:
              'Notifications were permanently denied. Open device Settings to turn on MediVault AI notifications.',
          statusBannerText:
              'Enable Notifications in App Settings, then return to continue.',
          statusBannerIcon: CupertinoIcons.gear,
          statusBannerBgColor: AppColors.errorTint,
          primaryButtonTitle: 'Open App Settings',
          primaryButtonIcon: CupertinoIcons.gear,
          secondaryButtonTitle: 'Continue Without Notifications',
        );
    }
  }
}

class _NotificationBenefitsBox extends StatelessWidget {
  const _NotificationBenefitsBox({required this.state});

  final NotificationPermissionUiState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      child: Column(
        children: <Widget>[
          _BenefitRow(
            iconPath: AssetConstants.icReport,
            iconColor: AppColors.primary,
            text: 'Instant alert when a prescription or lab report is ready',
          ),
          SizedBox(height: 8.h),
          _BenefitRow(
            iconPath: AssetConstants.icRiskAlert,
            iconColor: state == NotificationPermissionUiState.permanentlyDenied
                ? AppColors.error
                : AppColors.primary,
            text: 'Helpful notice if potential high-risk medicines are flagged',
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.iconPath,
    required this.iconColor,
    required this.text,
  });

  final String iconPath;
  final Color iconColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        CommonSvgIcon(iconPath, size: 17.sp, color: iconColor),
        SizedBox(width: 8.w),
        Expanded(
          child: CommonText(
            text,
            fontSize: 11.5.sp,
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _PermissionCardPresentation {
  const _PermissionCardPresentation({
    required this.heroIcon,
    required this.accentColor,
    required this.badgeBgColor,
    required this.title,
    required this.description,
    required this.primaryButtonTitle,
    required this.primaryButtonIcon,
    required this.secondaryButtonTitle,
    this.statusBannerText,
    this.statusBannerIcon,
    this.statusBannerBgColor,
  });

  final IconData heroIcon;
  final Color accentColor;
  final Color badgeBgColor;
  final String title;
  final String description;
  final String? statusBannerText;
  final IconData? statusBannerIcon;
  final Color? statusBannerBgColor;
  final String primaryButtonTitle;
  final IconData primaryButtonIcon;
  final String secondaryButtonTitle;
}
