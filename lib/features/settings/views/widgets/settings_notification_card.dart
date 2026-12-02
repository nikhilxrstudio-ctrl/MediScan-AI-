import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/enums/notification_permission_state.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_text.dart';

class SettingsNotificationCard extends StatelessWidget {
  const SettingsNotificationCard({
    super.key,
    required this.isAllowed,
    required this.permissionState,
    required this.isUpdating,
    required this.onToggle,
  });

  final bool isAllowed;
  final NotificationPermissionUiState permissionState;
  final bool isUpdating;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final badgeColor = isAllowed ? AppColors.successTint : AppColors.primaryTint;
    final iconColor = isAllowed ? AppColors.success : AppColors.primary;
    final statusLabel = isAllowed
        ? 'Notifications enabled'
        : 'Notifications off • Tap to allow';
    final statusColor = isAllowed ? AppColors.success : AppColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CommonText(
          'Notification Settings',
          fontSize: 12.5.sp,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 8.h),
        CommonCard(
          onTap: isUpdating ? null : onToggle,
          padding: EdgeInsets.symmetric(
            horizontal: AppDimensions.md,
            vertical: 11.h,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Center(
                  child: Icon(
                    isAllowed ? CupertinoIcons.bell_fill : CupertinoIcons.bell,
                    size: 20.sp,
                    color: iconColor,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    CommonText(
                      'Allow Notifications',
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                    SizedBox(height: 2.h),
                    CommonText(
                      statusLabel,
                      fontSize: 11.5.sp,
                      color: statusColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              CupertinoSwitch(
                value: isAllowed,
                activeTrackColor: AppColors.primary,
                onChanged: isUpdating ? null : (_) => onToggle(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
