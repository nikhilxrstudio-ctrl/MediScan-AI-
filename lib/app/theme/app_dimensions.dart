import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Responsive spacing, radius, and sizing tokens powered by ScreenUtil.
abstract final class AppDimensions {
  static double get xs => 4.w;
  static double get sm => 8.w;
  static double get md => 12.w;
  static double get lg => 16.w;
  static double get xl => 24.w;
  static double get xxl => 32.w;

  static double get vXs => 4.h;
  static double get vSm => 8.h;
  static double get vMd => 12.h;
  static double get vLg => 16.h;
  static double get vXl => 24.h;
  static double get vXxl => 32.h;

  static double get radiusSm => 8.r;
  static double get radiusMd => 12.r;
  static double get radiusLg => 16.r;
  static double get radiusPill => 100.r;

  static double get buttonHeight => 44.h;
  static double get iconSizeSm => 16.sp;
  static double get iconSizeMd => 20.sp;
  static double get iconSizeLg => 28.sp;
}
