import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// Centralized text widget with responsive typography defaults supporting both
/// the primary readable font (`Poppins`) and stylish display font (`KaushanScript`).
class CommonText extends StatelessWidget {
  const CommonText(
    this.text, {
    super.key,
    this.fontSize,
    this.fontWeight = FontWeight.w400,
    this.color = AppColors.textPrimary,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.height,
    this.style,
    this.isStylish = false,
    this.fontFamily,
  });

  final String text;
  final double? fontSize;
  final FontWeight fontWeight;
  final Color color;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final double? height;
  final TextStyle? style;
  final bool isStylish;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    final resolvedFamily =
        fontFamily ??
        style?.fontFamily ??
        (isStylish ? AppTextStyles.stylishFont : AppTextStyles.primaryFont);

    final effectiveStyle = (style ?? const TextStyle()).copyWith(
      fontFamily: resolvedFamily,
      fontSize: fontSize ?? style?.fontSize ?? 13.sp,
      fontWeight: isStylish ? FontWeight.w400 : (style?.fontWeight ?? fontWeight),
      color: style?.color ?? color,
      height: height ?? style?.height,
    );

    return Text(
      text,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow:
          overflow ?? (maxLines != null ? TextOverflow.ellipsis : null),
      style: effectiveStyle,
    );
  }
}
