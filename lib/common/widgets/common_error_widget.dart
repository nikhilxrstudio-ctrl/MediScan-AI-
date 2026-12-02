import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';
import 'common_button.dart';
import 'common_text.dart';

/// Standard error state display with an optional retry action.
class CommonErrorWidget extends StatelessWidget {
  const CommonErrorWidget({
    super.key,
    required this.message,
    this.title = 'Something went wrong',
    this.retryLabel = 'Try Again',
    this.onRetry,
    this.icon = CupertinoIcons.exclamationmark_circle,
  });

  final String message;
  final String title;
  final String retryLabel;
  final VoidCallback? onRetry;
  final IconData icon;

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
                color: AppColors.errorTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 30.sp,
                color: AppColors.error,
              ),
            ),
            SizedBox(height: 12.h),
            CommonText(
              title,
              fontSize: 14.5.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 6.h),
            CommonText(
              message,
              fontSize: 12.5.sp,
              color: AppColors.textSecondary,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...<Widget>[
              SizedBox(height: 16.h),
              CommonButton(
                title: retryLabel,
                onPressed: onRetry,
                width: 160.w,
                height: 42.h,
                variant: CommonButtonVariant.secondary,
                icon: CupertinoIcons.refresh,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
