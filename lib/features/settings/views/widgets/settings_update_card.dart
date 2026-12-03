import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_button.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../data/models/app_update_info.dart';

/// Displays current installed version, latest release preview metadata, live
/// update-check progress, and action controls inside Settings.
class SettingsUpdateCard extends StatelessWidget {
  const SettingsUpdateCard({
    super.key,
    required this.installedVersionLabel,
    required this.isChecking,
    required this.hasChecked,
    required this.isUpdateAvailable,
    this.latestUpdate,
    this.errorMessage,
    required this.onCheckForUpdates,
    required this.onPreviewUpdate,
  });

  final String installedVersionLabel;
  final bool isChecking;
  final bool hasChecked;
  final bool isUpdateAvailable;
  final AppUpdateInfo? latestUpdate;
  final String? errorMessage;
  final VoidCallback onCheckForUpdates;
  final VoidCallback onPreviewUpdate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CommonText(
          'App Updates',
          fontSize: 12.5.sp,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 8.h),
        CommonCard(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: BoxDecoration(
                      color: isUpdateAvailable
                          ? AppColors.primaryTint
                          : AppColors.secondaryTint,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      isUpdateAvailable
                          ? CupertinoIcons.arrow_down_circle_fill
                          : CupertinoIcons.sparkles,
                      color: AppColors.primary,
                      size: 18.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        CommonText(
                          'Version & In-App Update',
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w600,
                        ),
                        SizedBox(height: 2.h),
                        CommonText(
                          'Installed: $installedVersionLabel',
                          fontSize: 11.5.sp,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  _StatusPill(
                    isChecking: isChecking,
                    hasChecked: hasChecked,
                    isUpdateAvailable: isUpdateAvailable,
                    latestUpdate: latestUpdate,
                  ),
                ],
              ),
              if (isChecking) ...<Widget>[
                SizedBox(height: 12.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                  child: LinearProgressIndicator(
                    minHeight: 5.h,
                    backgroundColor: AppColors.primaryTint,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
                SizedBox(height: 6.h),
                CommonText(
                  'Checking latest MediVault AI release...',
                  fontSize: 11.5.sp,
                  color: AppColors.textSecondary,
                ),
              ],
              if (!isChecking &&
                  isUpdateAvailable &&
                  latestUpdate != null) ...<Widget>[
                SizedBox(height: 12.h),
                InkWell(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  onTap: onPreviewUpdate,
                  child: Container(
                    padding: EdgeInsets.all(11.w),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              CommonText(
                                'Update Available: ${latestUpdate!.versionTitle}',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                              SizedBox(height: 2.h),
                              CommonText(
                                '${latestUpdate!.displayVersion} • ${latestUpdate!.formattedSize}',
                                fontSize: 11.sp,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            CommonText(
                              'Update',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 2.w),
                            Icon(
                              CupertinoIcons.chevron_right,
                              size: 14.sp,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (!isChecking && hasChecked) ...<Widget>[
                SizedBox(height: 12.h),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 11.w,
                    vertical: 9.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successTint,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMd,
                    ),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.checkmark_seal_fill,
                        size: 16.sp,
                        color: AppColors.success,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: CommonText(
                          'All up to date • $installedVersionLabel',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!isChecking &&
                  errorMessage != null &&
                  errorMessage!.trim().isNotEmpty) ...<Widget>[
                SizedBox(height: 10.h),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorTint,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                  child: CommonText(
                    errorMessage!,
                    fontSize: 11.5.sp,
                    color: AppColors.error,
                  ),
                ),
              ],
              SizedBox(height: 12.h),
              if (isUpdateAvailable && latestUpdate != null && !isChecking)
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CommonButton(
                        title: 'Update Now (${latestUpdate!.displayVersion})',
                        icon: CupertinoIcons.arrow_down_circle_fill,
                        height: 44.h,
                        fontSize: 13.5.sp,
                        onPressed: onPreviewUpdate,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    SizedBox(
                      width: 44.h,
                      height: 44.h,
                      child: OutlinedButton(
                        onPressed: onCheckForUpdates,
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusPill,
                            ),
                          ),
                        ),
                        child: Icon(
                          CupertinoIcons.refresh,
                          size: 18.sp,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                )
              else
                CommonButton(
                  title: isChecking
                      ? 'Checking for Updates...'
                      : 'Check for Updates',
                  variant: isChecking
                      ? CommonButtonVariant.primary
                      : CommonButtonVariant.secondary,
                  icon: CupertinoIcons.arrow_clockwise,
                  isLoading: isChecking,
                  height: 44.h,
                  fontSize: 13.5.sp,
                  onPressed: isChecking ? null : onCheckForUpdates,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.isChecking,
    required this.hasChecked,
    required this.isUpdateAvailable,
    required this.latestUpdate,
  });

  final bool isChecking;
  final bool hasChecked;
  final bool isUpdateAvailable;
  final AppUpdateInfo? latestUpdate;

  @override
  Widget build(BuildContext context) {
    if (isChecking) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        ),
        child: CommonText(
          'Checking',
          fontSize: 11.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      );
    }

    if (isUpdateAvailable && latestUpdate != null) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        ),
        child: CommonText(
          'v${latestUpdate!.latestVersion} New',
          fontSize: 11.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.surface,
        ),
      );
    }

    if (hasChecked && latestUpdate != null) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: AppColors.successTint,
          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        ),
        child: CommonText(
          'All up to date',
          fontSize: 11.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.success,
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
