import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app_colors.dart';

/// Centralized responsive typography styles for MediScan AI.
///
/// Uses [primaryFont] (`Poppins`) for clean, legible clinical & UI text and
/// [stylishFont] (`KaushanScript`) for expressive brand/hero display titles.
abstract final class AppTextStyles {
  static const String primaryFont = 'Poppins';
  static const String stylishFont = 'KaushanScript';

  static TextStyle get brandDisplay => TextStyle(
    fontFamily: stylishFont,
    fontSize: 26.sp,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.25,
  );

  static TextStyle get h1 => TextStyle(
    fontFamily: primaryFont,
    fontSize: 20.sp,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.3,
  );

  static TextStyle get h2 => TextStyle(
    fontFamily: primaryFont,
    fontSize: 17.sp,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.3,
  );

  static TextStyle get h3 => TextStyle(
    fontFamily: primaryFont,
    fontSize: 15.sp,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  static TextStyle get bodyLarge => TextStyle(
    fontFamily: primaryFont,
    fontSize: 13.5.sp,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.45,
  );

  static TextStyle get bodyMedium => TextStyle(
    fontFamily: primaryFont,
    fontSize: 13.sp,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.45,
  );

  static TextStyle get bodySmall => TextStyle(
    fontFamily: primaryFont,
    fontSize: 11.5.sp,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  static TextStyle get label => TextStyle(
    fontFamily: primaryFont,
    fontSize: 12.5.sp,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get button => TextStyle(
    fontFamily: primaryFont,
    fontSize: 13.5.sp,
    fontWeight: FontWeight.w600,
    color: AppColors.surface,
  );
}
