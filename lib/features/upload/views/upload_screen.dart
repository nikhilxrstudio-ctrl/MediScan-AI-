import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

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
import '../../../common/widgets/gemini_api_key_bottom_sheet.dart';
import '../../../core/constants/asset_constants.dart';
import '../../../data/models/medical_report_model.dart';
import '../controllers/upload_controller.dart';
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
                CommonPageTitleHeader(
                  title: isMedicineMode
                      ? 'Scan Medicine Pack'
                      : 'Upload Medical Report',
                  subtitle: isMedicineMode
                      ? 'Upload at least 2 side photos (front & back) for full medicine details'
                      : 'Capture or pick a prescription or lab report',
                  isCollapsed: controller.showCollapsedTitle.value,
                ),
                SizedBox(height: 16.h),
                _ScanModeSelector(
                  selectedMode: controller.scanMode.value,
                  isEnabled: !isLoading,
                  onSelect: controller.switchScanMode,
                ),
                SizedBox(height: 14.h),
                CommonCard(
                  backgroundColor: AppColors.primaryTint.withValues(
                    alpha: 0.65,
                  ),
                  borderColor: AppColors.primary.withValues(alpha: 0.18),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                    canAddMoreSides: controller.canAddMoreMedicineSides,
                    isEnabled: !isLoading,
                    onPickGalleryForSide:
                        controller.pickMedicineSideFromGallery,
                    onCaptureCameraForSide:
                        controller.captureMedicineSideFromCamera,
                    onRemoveSide: controller.removeMedicineSide,
                    onPickMultipleFromGallery:
                        controller.pickMultipleMedicineSidesFromGallery,
                    onAddExtraSideSlot: controller.addMedicineSideSlot,
                  ),
                  if (errorMessage != null) ...<Widget>[
                    SizedBox(height: 12.h),
                    CommonCard(
                      backgroundColor: AppColors.errorTint,
                      borderColor: AppColors.error.withValues(alpha: 0.4),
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
                      borderColor: AppColors.error.withValues(alpha: 0.4),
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
                  onApiKeyRequired: _showApiKeySheet,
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

  Future<bool> _showApiKeySheet({String? reason}) {
    final hasUserKey = controller.hasUserGeminiApiKey;
    return GeminiApiKeyBottomSheet.show(
      hasUserKey: hasUserKey,
      maskedCurrentKey: controller.maskedGeminiApiKey,
      reasonMessage: reason,
      onSaveKey: controller.saveGeminiApiKey,
      onClearKey: hasUserKey ? controller.clearGeminiApiKey : null,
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
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _ModeTab(
              label: 'Medical Report',
              icon: CupertinoIcons.doc_text_fill,
              isSelected: selectedMode == UploadScanMode.report,
              onTap: isEnabled ? () => onSelect(UploadScanMode.report) : null,
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: _ModeTab(
              label: 'Medicine Pack',
              icon: CupertinoIcons.bandage_fill,
              isSelected: selectedMode == UploadScanMode.medicine,
              onTap: isEnabled
                  ? () => onSelect(UploadScanMode.medicine)
                  : null,
            ),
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 15.sp,
              color: isSelected ? AppColors.surface : AppColors.textSecondary,
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: CommonText(
                label,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.surface : AppColors.textSecondary,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
