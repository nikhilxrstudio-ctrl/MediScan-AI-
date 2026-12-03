import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_bottom_sheet.dart';
import '../../../../common/widgets/common_button.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../data/models/app_update_info.dart';

/// Current stage of downloading and launching an in-app APK update.
enum AppUpdateInstallStage {
  ready,
  downloading,
  downloaded,
  permissionRequired,
  error,
}

/// Interactive bottom sheet showing the latest version preview, release notes,
/// live APK download progress, and direct Android in-app installation CTA.
class AppUpdateBottomSheet extends StatelessWidget {
  const AppUpdateBottomSheet({
    super.key,
    required this.installedVersionLabel,
    required this.update,
    required this.isUpdateAvailable,
    required this.stage,
    required this.downloadProgress,
    required this.downloadedBytes,
    required this.totalBytes,
    this.statusMessage,
    required this.onPrimaryAction,
    required this.onCancelDownload,
    required this.onOpenWebsite,
    this.onClose,
  });

  final String installedVersionLabel;
  final AppUpdateInfo update;
  final bool isUpdateAvailable;
  final AppUpdateInstallStage stage;
  final double downloadProgress;
  final int downloadedBytes;
  final int totalBytes;
  final String? statusMessage;
  final VoidCallback onPrimaryAction;
  final VoidCallback onCancelDownload;
  final VoidCallback onOpenWebsite;
  final VoidCallback? onClose;

  static Future<void> show({
    required Widget Function() builder,
    bool isDismissible = true,
  }) {
    return CommonBottomSheet.show<void>(
      title: 'App Update & Version Preview',
      isDismissible: isDismissible,
      enableDrag: isDismissible,
      child: builder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTotal = totalBytes > 0 ? totalBytes : update.apkSizeBytes;
    final clampedProgress = downloadProgress.clamp(0.0, 1.0);
    final percent = (clampedProgress * 100).round();

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _VersionPreviewBanner(
            installedVersionLabel: installedVersionLabel,
            update: update,
            isUpdateAvailable: isUpdateAvailable,
          ),
          if (update.releaseNotes.isNotEmpty) ...<Widget>[
            SizedBox(height: 14.h),
            CommonText(
              'What’s New in ${update.versionTitle}',
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
            ),
            SizedBox(height: 8.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: update.releaseNotes
                    .map(
                      (String note) => Padding(
                        padding: EdgeInsets.only(bottom: 6.h),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: EdgeInsets.only(top: 5.h),
                              child: Container(
                                width: 6.w,
                                height: 6.w,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: CommonText(
                                note,
                                fontSize: 12.sp,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          ],
          if (stage == AppUpdateInstallStage.downloading ||
              stage == AppUpdateInstallStage.downloaded ||
              stage == AppUpdateInstallStage.permissionRequired) ...<Widget>[
            SizedBox(height: 14.h),
            _DownloadProgressPanel(
              stage: stage,
              progress: clampedProgress,
              percent: percent,
              downloadedLabel: _formatMb(downloadedBytes),
              totalLabel: effectiveTotal > 0
                  ? _formatMb(effectiveTotal)
                  : update.formattedSize,
            ),
          ],
          if (statusMessage != null &&
              statusMessage!.trim().isNotEmpty) ...<Widget>[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(11.w),
              decoration: BoxDecoration(
                color: stage == AppUpdateInstallStage.error
                    ? AppColors.errorTint
                    : stage == AppUpdateInstallStage.permissionRequired
                        ? AppColors.warningTint
                        : AppColors.primaryTint,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(
                  color: stage == AppUpdateInstallStage.error
                      ? AppColors.error.withValues(alpha: 0.3)
                      : stage == AppUpdateInstallStage.permissionRequired
                          ? AppColors.warning.withValues(alpha: 0.35)
                          : AppColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    stage == AppUpdateInstallStage.error
                        ? CupertinoIcons.exclamationmark_circle_fill
                        : stage == AppUpdateInstallStage.permissionRequired
                            ? CupertinoIcons.shield_lefthalf_fill
                            : CupertinoIcons.info_circle_fill,
                    size: 16.sp,
                    color: stage == AppUpdateInstallStage.error
                        ? AppColors.error
                        : stage == AppUpdateInstallStage.permissionRequired
                            ? AppColors.warning
                            : AppColors.primary,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: CommonText(
                      statusMessage!,
                      fontSize: 11.5.sp,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 16.h),
          if (stage == AppUpdateInstallStage.downloading)
            CommonButton(
              title: 'Cancel Download',
              variant: CommonButtonVariant.secondary,
              icon: CupertinoIcons.xmark_circle,
              onPressed: onCancelDownload,
            )
          else if (isUpdateAvailable)
            CommonButton(
              title: switch (stage) {
                AppUpdateInstallStage.downloaded => 'Install Update Now',
                AppUpdateInstallStage.permissionRequired =>
                  'Grant & Install Update',
                AppUpdateInstallStage.error => 'Retry In-App Update',
                _ => 'Update Now (${update.formattedSize})',
              },
              icon: CupertinoIcons.arrow_down_circle_fill,
              onPressed: onPrimaryAction,
            )
          else
            CommonButton(
              title: 'Done',
              icon: CupertinoIcons.check_mark_circled_solid,
              onPressed: onClose ?? () => Navigator.of(context).maybePop(),
            ),
          SizedBox(height: 10.h),
          CommonButton(
            title: 'Open Download Page in Browser',
            variant: CommonButtonVariant.secondary,
            icon: CupertinoIcons.globe,
            height: 44.h,
            onPressed: stage == AppUpdateInstallStage.downloading
                ? null
                : onOpenWebsite,
          ),
        ],
      ),
    );
  }

  static String _formatMb(int bytes) {
    if (bytes <= 0) return '0.0 MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _VersionPreviewBanner extends StatelessWidget {
  const _VersionPreviewBanner({
    required this.installedVersionLabel,
    required this.update,
    required this.isUpdateAvailable,
  });

  final String installedVersionLabel;
  final AppUpdateInfo update;
  final bool isUpdateAvailable;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.primaryTint.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38.w,
                height: 38.w,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(11.r),
                ),
                child: Icon(
                  isUpdateAvailable
                      ? CupertinoIcons.sparkles
                      : CupertinoIcons.checkmark_seal_fill,
                  color: AppColors.surface,
                  size: 20.sp,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CommonText(
                      update.versionTitle,
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    SizedBox(height: 2.h),
                    CommonText(
                      'Latest: ${update.displayVersion} • ${update.formattedSize}',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: isUpdateAvailable
                      ? AppColors.primary
                      : AppColors.successTint,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: CommonText(
                  isUpdateAvailable ? 'NEW' : 'LATEST',
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w700,
                  color: isUpdateAvailable
                      ? AppColors.surface
                      : AppColors.success,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: CommonText(
                    'Installed: $installedVersionLabel',
                    fontSize: 11.5.sp,
                    color: AppColors.textSecondary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: 8.w),
                Flexible(
                  child: CommonText(
                    update.releasedAt.isNotEmpty
                        ? update.releasedAt
                        : update.versionTag,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadProgressPanel extends StatelessWidget {
  const _DownloadProgressPanel({
    required this.stage,
    required this.progress,
    required this.percent,
    required this.downloadedLabel,
    required this.totalLabel,
  });

  final AppUpdateInstallStage stage;
  final double progress;
  final int percent;
  final String downloadedLabel;
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    final isComplete = stage != AppUpdateInstallStage.downloading;
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: isComplete ? AppColors.successTint : AppColors.secondaryTint,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(
          color: isComplete
              ? AppColors.success.withValues(alpha: 0.3)
              : AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: CommonText(
                  isComplete
                      ? 'Update APK ready to install'
                      : 'Downloading update package...',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isComplete ? AppColors.success : AppColors.textPrimary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: 8.w),
              CommonText(
                isComplete ? '100%' : '$percent%',
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: isComplete ? AppColors.success : AppColors.primary,
              ),
            ],
          ),
          SizedBox(height: 8.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
            child: LinearProgressIndicator(
              value: isComplete ? 1.0 : (progress > 0 ? progress : null),
              minHeight: 7.h,
              backgroundColor: AppColors.surface,
              valueColor: AlwaysStoppedAnimation<Color>(
                isComplete ? AppColors.success : AppColors.primary,
              ),
            ),
          ),
          SizedBox(height: 6.h),
          CommonText(
            isComplete
                ? 'Size: $totalLabel • Saved in app update cache'
                : '$downloadedLabel of $totalLabel',
            fontSize: 11.sp,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
