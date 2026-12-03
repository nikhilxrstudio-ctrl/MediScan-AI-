import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';
import 'common_text.dart';

/// Standard bottom-sheet foundation with header, handle bar, top breathing
/// space, and keyboard-safe scroll constraints.
class CommonBottomSheet extends StatelessWidget {
  const CommonBottomSheet({
    super.key,
    required this.child,
    this.title,
  });

  final Widget child;
  final String? title;

  static Future<T?> show<T>({
    required Widget child,
    String? title,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return Get.bottomSheet<T>(
      CommonBottomSheet(
        title: title,
        child: child,
      ),
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusLg),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get.bottomSheet already pads the sheet above MediaQuery.viewInsets.bottom
    // and strips padding.top, so use viewPadding.top + 56.h against the
    // remaining route height to always keep visible background space at the top.
    final viewPaddingTop = MediaQuery.viewPaddingOf(context).top;
    final topReserve = viewPaddingTop + 56.h;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final maxSheetHeight = (constraints.maxHeight - topReserve).clamp(
          180.0,
          constraints.maxHeight,
        );

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxSheetHeight),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppDimensions.lg,
                12.h,
                AppDimensions.lg,
                AppDimensions.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  ),
                  if (title != null) ...<Widget>[
                    SizedBox(height: 14.h),
                    CommonText(
                      title!,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ],
                  SizedBox(height: 12.h),
                  Flexible(child: child),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
