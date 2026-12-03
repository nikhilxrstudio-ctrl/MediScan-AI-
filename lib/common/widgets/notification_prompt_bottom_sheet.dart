import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme/app_colors.dart';
import 'common_bottom_sheet.dart';
import 'common_button.dart';
import 'common_text.dart';

/// Shared bottom sheet prompted when notifications are turned off in-app or
/// denied in device Settings, allowing the user to enable and request OS permission.
class NotificationPromptBottomSheet extends StatefulWidget {
  const NotificationPromptBottomSheet({
    super.key,
    required this.onAllowPressed,
    required this.onOpenSettings,
    required this.isPermanentlyDenied,
  });

  final Future<bool> Function() onAllowPressed;
  final Future<void> Function() onOpenSettings;
  final bool Function() isPermanentlyDenied;

  static Future<void> show({
    required Future<bool> Function() onAllowPressed,
    required Future<void> Function() onOpenSettings,
    required bool Function() isPermanentlyDenied,
  }) {
    return CommonBottomSheet.show<void>(
      child: NotificationPromptBottomSheet(
        onAllowPressed: onAllowPressed,
        onOpenSettings: onOpenSettings,
        isPermanentlyDenied: isPermanentlyDenied,
      ),
    );
  }

  @override
  State<NotificationPromptBottomSheet> createState() =>
      _NotificationPromptBottomSheetState();
}

class _NotificationPromptBottomSheetState
    extends State<NotificationPromptBottomSheet> {
  bool _isBusy = false;
  bool _needsDeviceSettings = false;

  Future<void> _handleAllowTap() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);

    try {
      final granted = await widget.onAllowPressed();
      if (!mounted) return;

      if (granted) {
        Navigator.of(context).pop();
        return;
      }

      if (widget.isPermanentlyDenied()) {
        setState(() {
          _isBusy = false;
          _needsDeviceSettings = true;
        });
      } else {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted && _isBusy) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 58.w,
          height: 58.w,
          decoration: BoxDecoration(
            color: _needsDeviceSettings
                ? AppColors.warningTint
                : AppColors.primaryTint,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(
              _needsDeviceSettings
                  ? CupertinoIcons.bell_slash_fill
                  : CupertinoIcons.bell_fill,
              size: 26.sp,
              color: _needsDeviceSettings
                  ? AppColors.warning
                  : AppColors.primary,
            ),
          ),
        ),
        SizedBox(height: 12.h),
        CommonText(
          _needsDeviceSettings
              ? 'Permission Blocked by System'
              : 'Allow Report Notifications',
          fontSize: 15.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 6.h),
        CommonText(
          _needsDeviceSettings
              ? 'Notifications are blocked in device Settings. Open Settings to enable alerts, or continue with notifications off.'
              : 'Allow MediVault AI to notify you when report scans finish or when high-risk medicine warnings are found.',
          fontSize: 12.sp,
          color: AppColors.textSecondary,
          textAlign: TextAlign.center,
          height: 1.45,
        ),
        SizedBox(height: 18.h),
        if (_needsDeviceSettings)
          CommonButton(
            title: 'Open Device Settings',
            icon: CupertinoIcons.gear,
            onPressed: () async {
              Navigator.of(context).pop();
              await widget.onOpenSettings();
            },
          )
        else
          CommonButton(
            title: 'Allow Notifications',
            icon: CupertinoIcons.bell,
            isLoading: _isBusy,
            onPressed: _handleAllowTap,
          ),
        SizedBox(height: 8.h),
        CommonButton(
          title: 'Not Now',
          variant: CommonButtonVariant.secondary,
          isEnabled: !_isBusy,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
