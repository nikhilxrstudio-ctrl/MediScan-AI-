import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_button.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/asset_constants.dart';

/// Multi-side packaging picker requiring at least 2 photos (e.g., Front & Back)
/// with optional extra sides up to [AppConstants.maxMedicineSideImages].
class MedicineSidesPicker extends StatelessWidget {
  const MedicineSidesPicker({
    super.key,
    required this.sidePaths,
    required this.uploadedCount,
    required this.canAddMoreSides,
    required this.isEnabled,
    required this.onPickGalleryForSide,
    required this.onCaptureCameraForSide,
    required this.onRemoveSide,
    required this.onPickMultipleFromGallery,
    required this.onAddExtraSideSlot,
  });

  final List<String?> sidePaths;
  final int uploadedCount;
  final bool canAddMoreSides;
  final bool isEnabled;
  final ValueChanged<int> onPickGalleryForSide;
  final ValueChanged<int> onCaptureCameraForSide;
  final ValueChanged<int> onRemoveSide;
  final VoidCallback onPickMultipleFromGallery;
  final VoidCallback onAddExtraSideSlot;

  @override
  Widget build(BuildContext context) {
    final hasMinimum = uploadedCount >= AppConstants.minMedicineSideImages;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildStatusBanner(hasMinimum),
        SizedBox(height: 10.h),
        CommonButton(
          title: 'Pick Multiple Sides from Gallery',
          svgIconPath: AssetConstants.icGallery,
          variant: CommonButtonVariant.secondary,
          isEnabled: isEnabled,
          onPressed: onPickMultipleFromGallery,
        ),
        SizedBox(height: 14.h),
        ...List<Widget>.generate(sidePaths.length, (index) {
          return Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: _MedicineSideSlotCard(
              index: index,
              imagePath: sidePaths[index],
              isEnabled: isEnabled,
              onGalleryTap: () => onPickGalleryForSide(index),
              onCameraTap: () => onCaptureCameraForSide(index),
              onRemoveTap: () => onRemoveSide(index),
            ),
          );
        }),
        if (canAddMoreSides)
          CommonButton(
            title: 'Add Another Side Photo (Side ${sidePaths.length + 1})',
            icon: CupertinoIcons.plus_circle,
            variant: CommonButtonVariant.secondary,
            isEnabled: isEnabled,
            onPressed: onAddExtraSideSlot,
          ),
      ],
    );
  }

  Widget _buildStatusBanner(bool hasMinimum) {
    final bgColor = hasMinimum ? AppColors.successTint : AppColors.warningTint;
    final borderColor = (hasMinimum ? AppColors.success : AppColors.warning)
        .withValues(alpha: 0.45);
    final accentColor = hasMinimum ? AppColors.success : AppColors.warning;
    final label = hasMinimum
        ? '$uploadedCount side photos ready for full analysis'
        : '$uploadedCount of ${AppConstants.minMedicineSideImages} minimum side photos added';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            hasMinimum
                ? CupertinoIcons.checkmark_seal_fill
                : CupertinoIcons.photo_on_rectangle,
            size: 18.sp,
            color: accentColor,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: CommonText(
              label,
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicineSideSlotCard extends StatelessWidget {
  const _MedicineSideSlotCard({
    required this.index,
    required this.imagePath,
    required this.isEnabled,
    required this.onGalleryTap,
    required this.onCameraTap,
    required this.onRemoveTap,
  });

  final int index;
  final String? imagePath;
  final bool isEnabled;
  final VoidCallback onGalleryTap;
  final VoidCallback onCameraTap;
  final VoidCallback onRemoveTap;

  @override
  Widget build(BuildContext context) {
    final hasImage = imagePath != null && imagePath!.trim().isNotEmpty;
    final isRequired = index < AppConstants.minMedicineSideImages;
    final title = _slotTitle(index);
    final subtitle = _slotHint(index);

    return CommonCard(
      padding: EdgeInsets.all(14.w),
      borderColor: hasImage
          ? AppColors.primary.withValues(alpha: 0.45)
          : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 28.w,
                height: 28.w,
                decoration: BoxDecoration(
                  color: hasImage ? AppColors.primary : AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Center(
                  child: CommonText(
                    '${index + 1}',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: hasImage ? AppColors.surface : AppColors.primary,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: CommonText(
                            title,
                            fontSize: 13.5.sp,
                            fontWeight: FontWeight.w700,
                            maxLines: 1,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: isRequired
                                ? AppColors.primaryTint
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusSm,
                            ),
                          ),
                          child: CommonText(
                            isRequired ? 'Required' : 'Optional',
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w600,
                            color: isRequired
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 2.h),
                    CommonText(
                      subtitle,
                      fontSize: 11.sp,
                      color: AppColors.textSecondary,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              if (hasImage || index >= AppConstants.minMedicineSideImages)
                IconButton(
                  onPressed: isEnabled ? onRemoveTap : null,
                  tooltip: hasImage ? 'Clear photo' : 'Remove side',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 20.sp,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          if (hasImage) ...<Widget>[
            SizedBox(height: 10.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              child: Image.file(
                File(imagePath!),
                height: 136.h,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
          SizedBox(height: 12.h),
          Row(
            children: <Widget>[
              Expanded(
                child: CommonButton(
                  title: hasImage ? 'Replace Gallery' : 'Gallery',
                  svgIconPath: AssetConstants.icGallery,
                  variant: CommonButtonVariant.secondary,
                  fontSize: 12.sp,
                  horizontalPadding: 10.w,
                  isEnabled: isEnabled,
                  onPressed: onGalleryTap,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: CommonButton(
                  title: hasImage ? 'Retake Photo' : 'Camera',
                  svgIconPath: AssetConstants.icCamera,
                  variant: CommonButtonVariant.secondary,
                  fontSize: 12.sp,
                  horizontalPadding: 10.w,
                  isEnabled: isEnabled,
                  onPressed: onCameraTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _slotTitle(int index) {
    switch (index) {
      case 0:
        return 'Side 1 • Front View';
      case 1:
        return 'Side 2 • Back / Label';
      case 2:
        return 'Side 3 • Composition / Side';
      default:
        return 'Side ${index + 1} • Extra Angle';
    }
  }

  String _slotHint(int index) {
    switch (index) {
      case 0:
        return 'Front of box, strip, bottle, or tube showing product name';
      case 1:
        return 'Back panel with ingredients, usage directions & warnings';
      default:
        return 'Optional extra side, dosage chart, or leaflet photo';
    }
  }
}
