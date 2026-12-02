import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_button.dart';
import '../../../../common/widgets/common_text.dart';

/// Sticky bottom bar on Analysis Result displaying extracted checkup/contact details
/// alongside proportional Set Reminder (60%) and Call (40%) actions.
class AnalysisBottomActionBar extends StatelessWidget {
  const AnalysisBottomActionBar({
    super.key,
    this.nextCheckupLabel,
    this.contactNumber,
    this.onSetReminder,
    this.onCall,
  });

  final String? nextCheckupLabel;
  final String? contactNumber;
  final VoidCallback? onSetReminder;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final showReminder = onSetReminder != null;
    final showCall = onCall != null;
    if (!showReminder && !showCall) {
      return const SizedBox.shrink();
    }

    final checkupText = nextCheckupLabel?.trim() ?? '';
    final phoneText = contactNumber?.trim() ?? '';
    final hasDetails = checkupText.isNotEmpty || phoneText.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          top: BorderSide(color: AppColors.border, width: 0.9),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF6D28D9).withValues(alpha: 0.06),
            blurRadius: 16.r,
            offset: Offset(0, -4.h),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppDimensions.lg,
            12.h,
            AppDimensions.lg,
            14.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (hasDetails) ...<Widget>[
                Row(
                  mainAxisAlignment: checkupText.isEmpty
                      ? MainAxisAlignment.end
                      : MainAxisAlignment.start,
                  children: <Widget>[
                    if (checkupText.isNotEmpty)
                      Expanded(
                        child: _DetailChip(
                          icon: CupertinoIcons.calendar,
                          label: 'Next Checkup: $checkupText',
                          color: AppColors.primary,
                        ),
                      ),
                    if (checkupText.isNotEmpty && phoneText.isNotEmpty)
                      SizedBox(width: 10.w),
                    if (phoneText.isNotEmpty)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: checkupText.isNotEmpty ? 160.w : 320.w,
                        ),
                        child: _DetailChip(
                          icon: CupertinoIcons.phone,
                          label: phoneText,
                          color: AppColors.textPrimary,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 10.h),
              ],
              _buildButtonRow(showReminder: showReminder, showCall: showCall),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButtonRow({
    required bool showReminder,
    required bool showCall,
  }) {
    if (showReminder && showCall) {
      return Row(
        children: <Widget>[
          Expanded(
            flex: 6,
            child: CommonButton(
              title: 'Set Reminder',
              icon: CupertinoIcons.calendar_badge_plus,
              horizontalPadding: 12.w,
              onPressed: onSetReminder,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            flex: 4,
            child: CommonButton(
              title: 'Call',
              icon: CupertinoIcons.phone_fill,
              variant: CommonButtonVariant.secondary,
              horizontalPadding: 12.w,
              onPressed: onCall,
            ),
          ),
        ],
      );
    }

    if (showReminder) {
      return CommonButton(
        title: 'Set Reminder',
        icon: CupertinoIcons.calendar_badge_plus,
        onPressed: onSetReminder,
      );
    }

    return CommonButton(
      title: 'Call',
      icon: CupertinoIcons.phone_fill,
      onPressed: onCall,
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14.sp, color: color),
        SizedBox(width: 5.w),
        Flexible(
          child: CommonText(
            label,
            fontSize: 11.5.sp,
            fontWeight: FontWeight.w600,
            color: color,
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}
