import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';
import '../../core/constants/asset_constants.dart';
import 'common_button.dart';
import 'common_card.dart';
import 'common_text.dart';

/// Reusable image-selection and preview widget supporting gallery, camera,
/// validation error display, and selected image preview.
class CommonImagePicker extends StatelessWidget {
  const CommonImagePicker({
    super.key,
    required this.onGalleryTap,
    required this.onCameraTap,
    this.onPdfTap,
    this.selectedImagePath,
    this.selectedFileName,
    this.errorMessage,
    this.onClearTap,
    this.isEnabled = true,
  });

  final VoidCallback onGalleryTap;
  final VoidCallback onCameraTap;
  final VoidCallback? onPdfTap;
  final VoidCallback? onClearTap;
  final String? selectedImagePath;
  final String? selectedFileName;
  final String? errorMessage;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final hasImage =
        selectedImagePath != null && selectedImagePath!.trim().isNotEmpty;

    return CommonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: CommonButton(
                  title: 'Gallery',
                  svgIconPath: AssetConstants.icGallery,
                  variant: CommonButtonVariant.secondary,
                  isEnabled: isEnabled,
                  onPressed: onGalleryTap,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: CommonButton(
                  title: 'Camera',
                  svgIconPath: AssetConstants.icCamera,
                  variant: CommonButtonVariant.secondary,
                  isEnabled: isEnabled,
                  onPressed: onCameraTap,
                ),
              ),
            ],
          ),
          if (onPdfTap != null) ...<Widget>[
            SizedBox(height: 10.h),
            CommonButton(
              title: 'Select PDF Document',
              svgIconPath: AssetConstants.icPdfDoc,
              variant: CommonButtonVariant.secondary,
              isEnabled: isEnabled,
              onPressed: onPdfTap,
            ),
          ],
          if (hasImage) ...<Widget>[
            SizedBox(height: 12.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              child: Image.file(
                File(selectedImagePath!),
                height: 180.h,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            if (selectedFileName != null || onClearTap != null) ...<Widget>[
              SizedBox(height: 8.h),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CommonText(
                      selectedFileName ?? '',
                      fontSize: 12.sp,
                      color: AppColors.textSecondary,
                      maxLines: 1,
                    ),
                  ),
                  if (onClearTap != null)
                    TextButton(
                      onPressed: isEnabled ? onClearTap : null,
                      child: CommonText(
                        'Remove',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                ],
              ),
            ],
          ],
          if (errorMessage != null && errorMessage!.trim().isNotEmpty) ...<Widget>[
            SizedBox(height: 8.h),
            CommonText(
              errorMessage!,
              fontSize: 11.5.sp,
              color: AppColors.error,
            ),
          ],
        ],
      ),
    );
  }
}
