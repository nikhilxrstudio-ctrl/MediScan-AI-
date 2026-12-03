import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';
import 'common_svg_icon.dart';
import 'common_text.dart';

enum CommonButtonVariant {
  primary,
  secondary,
}

/// Reusable button supporting primary/secondary variants, loading state,
/// disabled state, optional icon, and custom dimensions.
class CommonButton extends StatelessWidget {
  const CommonButton({
    super.key,
    required this.title,
    required this.onPressed,
    this.isLoading = false,
    this.isEnabled = true,
    this.icon,
    this.svgIconPath,
    this.width,
    this.height,
    this.fontSize,
    this.horizontalPadding,
    this.variant = CommonButtonVariant.primary,
  });

  final String title;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isEnabled;
  final IconData? icon;
  final String? svgIconPath;
  final double? width;
  final double? height;
  final double? fontSize;
  final double? horizontalPadding;
  final CommonButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final canTap = isEnabled && !isLoading && onPressed != null;
    final isPrimary = variant == CommonButtonVariant.primary;

    final backgroundColor = isPrimary
        ? (canTap ? AppColors.primary : AppColors.primary.withValues(alpha: 0.45))
        : (canTap ? AppColors.primaryTint : AppColors.background);

    final foregroundColor = isPrimary
        ? AppColors.surface
        : (canTap ? AppColors.primary : AppColors.textSecondary);

    final borderSide = isPrimary
        ? BorderSide.none
        : BorderSide(
            color: canTap
                ? AppColors.primary.withValues(alpha: 0.28)
                : AppColors.border,
            width: 1,
          );

    final pillRadius = BorderRadius.circular(AppDimensions.radiusPill);

    return Container(
      width: width ?? double.infinity,
      height: height ?? AppDimensions.buttonHeight,
      decoration: BoxDecoration(
        borderRadius: pillRadius,
        boxShadow: isPrimary && canTap
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 14.r,
                  offset: Offset(0, 5.h),
                ),
              ]
            : null,
      ),
      child: ElevatedButton(
        onPressed: canTap ? onPressed : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: backgroundColor,
          disabledBackgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          disabledForegroundColor: foregroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: pillRadius,
            side: borderSide,
          ),
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding ?? 18.w),
        ),
        child: isLoading
            ? SizedBox(
                width: 20.w,
                height: 20.w,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (svgIconPath != null) ...<Widget>[
                    CommonSvgIcon(
                      svgIconPath!,
                      size: 16.sp,
                      color: foregroundColor,
                    ),
                    SizedBox(width: 6.w),
                  ] else if (icon != null) ...<Widget>[
                    Icon(icon, size: 16.sp, color: foregroundColor),
                    SizedBox(width: 6.w),
                  ],
                  Flexible(
                    child: CommonText(
                      title,
                      fontSize: fontSize ?? 13.5.sp,
                      fontWeight: FontWeight.w600,
                      color: foregroundColor,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
