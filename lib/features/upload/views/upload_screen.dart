import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/enums/app_status.dart';
import '../../../common/enums/upload_scan_mode.dart';
import '../../../common/widgets/common_app_bar.dart';
import '../../../common/widgets/common_button.dart';
import '../../../common/widgets/common_card.dart';
import '../../../common/widgets/common_image_picker.dart';
import '../../../common/widgets/common_svg_icon.dart';
import '../../../common/widgets/common_text.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../../../core/constants/asset_constants.dart';
import '../../../data/models/daily_usage_quota.dart';
import '../../../data/models/medical_report_model.dart';
import '../controllers/upload_controller.dart';
import 'widgets/daily_scan_limit_bottom_sheet.dart';
import 'widgets/duplicate_report_bottom_sheet.dart';
import 'widgets/medicine_sides_picker.dart';
import 'widgets/selected_file_preview_card.dart';

class UploadScreen extends GetView<UploadController> {
  const UploadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonTopBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Obx(
            () => CommonCollapsibleAppBar(
              title: controller.isMedicineMode
                  ? 'Scan Medicine Pack'
                  : 'Upload Medical Report',
              showBackButton: true,
              isCollapsed: controller.showCollapsedTitle.value,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Obx(() {
            final isLoading = controller.status.value.isLoading;
            final isMedicineMode = controller.isMedicineMode;
            final isImage = controller.isSelectedImage.value;
            final filePath = controller.selectedFilePath.value;
            final fileName = controller.selectedFileName.value;
            final fileSize = controller.selectedFileSize.value;
            final errorMessage = controller.errorMessage.value;
            final sidePaths = controller.medicineSidePaths.toList(
              growable: false,
            );
            final uploadedCount = controller.uploadedMedicineSideCount;

            return ListView(
              controller: controller.scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppDimensions.lg,
                4.h,
                AppDimensions.lg,
                AppDimensions.lg,
              ),
              children: <Widget>[
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: KeyedSubtree(
                    key: ValueKey<UploadScanMode>(controller.scanMode.value),
                    child: CommonPageTitleHeader(
                      title: isMedicineMode
                          ? 'Scan Medicine Pack'
                          : 'Upload Medical Report',
                      subtitle: isMedicineMode
                          ? 'Upload 2+ medicine side photos for details'
                          : 'Capture or pick a prescription or lab report',
                      subtitleMaxLines: 1,
                      isCollapsed: controller.showCollapsedTitle.value,
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                _ScanModeSelector(
                  selectedMode: controller.scanMode.value,
                  isEnabled: !isLoading,
                  onSelect: controller.switchScanMode,
                ),
                SizedBox(height: 14.h),
                AnimatedSize(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) {
                      return Stack(
                        alignment: Alignment.topCenter,
                        children: <Widget>[
                          ...previousChildren,
                          ?currentChild,
                        ],
                      );
                    },
                    transitionBuilder: (child, animation) {
                      final isMedicineChild =
                          child.key ==
                          const ValueKey<UploadScanMode>(
                            UploadScanMode.medicine,
                          );
                      final sideOffset = isMedicineChild
                          ? const Offset(0.14, 0)
                          : const Offset(-0.14, 0);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: sideOffset,
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey<UploadScanMode>(controller.scanMode.value),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          CommonCard(
                            backgroundColor: AppColors.primaryTint.withValues(
                              alpha: 0.65,
                            ),
                            borderColor: AppColors.primary.withValues(
                              alpha: 0.18,
                            ),
                            showShadow: false,
                            padding: EdgeInsets.all(14.w),
                            child: Row(
                              children: <Widget>[
                                CommonSvgIcon(
                                  AssetConstants.icUploadMedia,
                                  size: 22.sp,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      CommonText(
                                        isMedicineMode
                                            ? 'Upload All Sides of Medicine'
                                            : 'Select Document Source',
                                        fontSize: 13.5.sp,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                      SizedBox(height: 2.h),
                                      CommonText(
                                        isMedicineMode
                                            ? 'Minimum 2 side images (Front & Back). Shows purpose, usage, body area & side effects.'
                                            : 'JPG, PNG, WEBP, HEIC, or PDF (max 15 MB)',
                                        fontSize: 11.sp,
                                        color: AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 14.h),
                          if (isMedicineMode) ...<Widget>[
                            MedicineSidesPicker(
                              sidePaths: sidePaths,
                              uploadedCount: uploadedCount,
                              canAddMoreSides:
                                  controller.canAddMoreMedicineSides,
                              isEnabled: !isLoading,
                              onPickGalleryForSide:
                                  controller.pickMedicineSideFromGallery,
                              onCaptureCameraForSide:
                                  controller.captureMedicineSideFromCamera,
                              onRemoveSide: controller.removeMedicineSide,
                              onPickMultipleFromGallery:
                                  controller.pickMultipleMedicineSidesFromGallery,
                              onAddExtraSideSlot:
                                  controller.addMedicineSideSlot,
                            ),
                            if (errorMessage != null) ...<Widget>[
                              SizedBox(height: 12.h),
                              CommonCard(
                                backgroundColor: AppColors.errorTint,
                                borderColor: AppColors.error.withValues(
                                  alpha: 0.4,
                                ),
                                showShadow: false,
                                child: CommonText(
                                  errorMessage,
                                  fontSize: 12.sp,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ] else ...<Widget>[
                            CommonImagePicker(
                              onGalleryTap: controller.pickFromGallery,
                              onCameraTap: controller.captureFromCamera,
                              onPdfTap: controller.pickPdfDocument,
                              onClearTap: controller.clearSelectedFile,
                              selectedImagePath: isImage ? filePath : null,
                              selectedFileName: isImage ? fileName : null,
                              errorMessage: isImage ? errorMessage : null,
                              isEnabled: !isLoading,
                            ),
                            if (!isImage && fileName != null) ...<Widget>[
                              SizedBox(height: 12.h),
                              SelectedFilePreviewCard(
                                fileName: fileName,
                                fileSize: fileSize ?? '',
                                onRemove: controller.clearSelectedFile,
                                isEnabled: !isLoading,
                              ),
                            ],
                            if (!isImage && errorMessage != null) ...<Widget>[
                              SizedBox(height: 12.h),
                              CommonCard(
                                backgroundColor: AppColors.errorTint,
                                borderColor: AppColors.error.withValues(
                                  alpha: 0.4,
                                ),
                                showShadow: false,
                                child: CommonText(
                                  errorMessage,
                                  fontSize: 12.sp,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppDimensions.lg,
              10.h,
              AppDimensions.lg,
              AppDimensions.lg,
            ),
            child: Obx(() {
              final isLoading = controller.status.value.isLoading;
              final isMedicine = controller.isMedicineMode;
              final canSubmit = controller.canSubmitAnalysis;

              return CommonButton(
                title: isLoading
                    ? 'Analyzing...'
                    : (isMedicine ? 'Analyze Medicine' : 'Analyze Report'),
                icon: CupertinoIcons.sparkles,
                isLoading: isLoading,
                isEnabled: canSubmit,
                onPressed: () => controller.analyzeReport(
                  onDuplicateFound: _showDuplicateReportSheet,
                  onDailyLimitReached: _showDailyLimitSheet,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  void _showDuplicateReportSheet(MedicalReportModel existingReport) {
    DuplicateReportBottomSheet.show(
      report: existingReport,
      languageLabel: controller.selectedLanguageLabel,
      onViewReport: () => controller.openExistingReport(existingReport),
    );
  }

  void _showDailyLimitSheet(UploadScanMode mode, DailyUsageQuota quota) {
    final targetOtherMode = mode == UploadScanMode.report
        ? UploadScanMode.medicine
        : UploadScanMode.report;
    DailyScanLimitBottomSheet.show(
      mode: mode,
      quota: quota,
      onSwitchToOtherMode: () => controller.switchScanMode(targetOtherMode),
      onUpgrade: () => Get.toNamed<void>(AppRoutes.paywall),
    );
  }
}

class _ScanModeSelector extends StatelessWidget {
  const _ScanModeSelector({
    required this.selectedMode,
    required this.isEnabled,
    required this.onSelect,
  });

  final UploadScanMode selectedMode;
  final bool isEnabled;
  final ValueChanged<UploadScanMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final isMedicine = selectedMode == UploadScanMode.medicine;

    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment:
                  isMedicine ? Alignment.centerRight : Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.22),
                        blurRadius: 10.r,
                        offset: Offset(0, 3.h),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: _ModeTab(
                  label: 'Medical Report',
                  icon: CupertinoIcons.doc_text_fill,
                  isSelected: !isMedicine,
                  onTap:
                      isEnabled ? () => onSelect(UploadScanMode.report) : null,
                ),
              ),
              Expanded(
                child: _ModeTab(
                  label: 'Medicine Pack',
                  icon: CupertinoIcons.bandage_fill,
                  isSelected: isMedicine,
                  onTap: isEnabled
                      ? () => onSelect(UploadScanMode.medicine)
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final targetColor = isSelected ? AppColors.surface : AppColors.textSecondary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
        child: TweenAnimationBuilder<Color?>(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          tween: ColorTween(end: targetColor),
          builder: (context, animatedColor, child) {
            final foreground = animatedColor ?? targetColor;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  icon,
                  size: 15.sp,
                  color: foreground,
                ),
                SizedBox(width: 6.w),
                Flexible(
                  child: CommonText(
                    label,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                    maxLines: 1,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
