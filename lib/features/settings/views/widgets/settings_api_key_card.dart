import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';

/// Settings entry for managing the user's on-device Gemini API key.
class SettingsApiKeyCard extends StatelessWidget {
  const SettingsApiKeyCard({
    super.key,
    required this.hasUserKey,
    required this.hasConfiguredKey,
    required this.maskedKey,
    required this.onTap,
  });

  final bool hasUserKey;
  final bool hasConfiguredKey;
  final String maskedKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String statusText;
    final Color statusColor;
    final Color iconBgColor;
    final Color iconColor;

    if (hasUserKey) {
      final preview = maskedKey.trim();
      statusText = preview.isNotEmpty
          ? 'Custom key saved ($preview)'
          : 'Custom key saved on device';
      statusColor = AppColors.success;
      iconBgColor = AppColors.successTint;
      iconColor = AppColors.success;
    } else if (hasConfiguredKey) {
      statusText = 'Using built-in developer key';
      statusColor = AppColors.textSecondary;
      iconBgColor = AppColors.primaryTint;
      iconColor = AppColors.primary;
    } else {
      statusText = 'Not configured — tap to add API key';
      statusColor = AppColors.warning;
      iconBgColor = AppColors.warningTint;
      iconColor = AppColors.warning;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CommonText(
          'AI Settings',
          fontSize: 12.5.sp,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 8.h),
        CommonCard(
          onTap: onTap,
          padding: EdgeInsets.symmetric(
            horizontal: AppDimensions.md,
            vertical: 13.h,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Center(
                  child: Icon(
                    CupertinoIcons.sparkles,
                    size: 20.sp,
                    color: iconColor,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CommonText(
                      'Gemini API Key',
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                    SizedBox(height: 2.h),
                    CommonText(
                      statusText,
                      fontSize: 11.5.sp,
                      color: statusColor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Icon(
                CupertinoIcons.chevron_right,
                size: 16.sp,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
