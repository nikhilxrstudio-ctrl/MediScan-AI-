import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';
import 'common_button.dart';
import 'common_svg_icon.dart';
import 'common_text.dart';

/// Standard empty-state display with configurable message, icon, and action.
class CommonEmptyWidget extends StatelessWidget {
  const CommonEmptyWidget({
    super.key,
    required this.message,
    this.title,
    this.icon = CupertinoIcons.tray,
    this.svgIconPath,
    this.actionTitle,
    this.onAction,
  });

  final String message;
  final String? title;
  final IconData icon;
  final String? svgIconPath;
  final String? actionTitle;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppDimensions.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 64.w,
              height: 64.w,
              decoration: const BoxDecoration(
                color: AppColors.primaryTint,
                shape: BoxShape.circle,
              ),
              child: svgIconPath != null
                  ? Center(
                      child: CommonSvgIcon(
                        svgIconPath!,
                        size: 30.sp,
                        color: AppColors.primary,
                      ),
                    )
                  : Icon(
                      icon,
                      size: 30.sp,
                      color: AppColors.primary,
                    ),
            ),
            if (title != null) ...<Widget>[
              SizedBox(height: 12.h),
              CommonText(
                title!,
                fontSize: 14.5.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                textAlign: TextAlign.center,
              ),
            ],
            SizedBox(height: 6.h),
            CommonText(
              message,
              fontSize: 12.5.sp,
              color: AppColors.textSecondary,
              textAlign: TextAlign.center,
            ),
            if (actionTitle != null && onAction != null) ...<Widget>[
              SizedBox(height: 16.h),
              CommonButton(
                title: actionTitle!,
                onPressed: onAction,
                width: 180.w,
                height: 42.h,
                variant: CommonButtonVariant.secondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
