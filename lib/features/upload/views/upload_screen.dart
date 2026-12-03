import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/enums/app_status.dart';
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
              title: 'Upload Medical Report',
              showBackButton: true,
              isCollapsed: controller.showCollapsedTitle.value,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Obx(() {
            final isLoading = controller.status.value.isLoading;
            final isImage = controller.isSelectedImage.value;
            final filePath = controller.selectedFilePath.value;
            final fileName = controller.selectedFileName.value;
            final fileSize = controller.selectedFileSize.value;
            final errorMessage = controller.errorMessage.value;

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
                  title: 'Upload Medical Report',
                  subtitle: 'Capture or pick a prescription or lab report',
                  isCollapsed: controller.showCollapsedTitle.value,
                ),
                SizedBox(height: 18.h),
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
                              'Select Document Source',
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            SizedBox(height: 2.h),
                            CommonText(
                              'JPG, PNG, WEBP, HEIC, or PDF (max 15 MB)',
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
              return CommonButton(
                title: isLoading ? 'Analyzing...' : 'Analyze Report',
                icon: CupertinoIcons.sparkles,
                isLoading: isLoading,
                isEnabled: controller.hasSelectedFile,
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
