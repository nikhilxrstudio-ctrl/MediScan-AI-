import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/enums/report_language.dart';
import '../../../../common/widgets/common_bottom_sheet.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_svg_icon.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';

class SettingsLanguageCard extends StatelessWidget {
  const SettingsLanguageCard({
    super.key,
    required this.selectedLanguage,
    required this.onLanguageSelected,
  });

  final ReportLanguage selectedLanguage;
  final ValueChanged<ReportLanguage> onLanguageSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CommonText(
          'Language Settings',
          fontSize: 12.5.sp,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 8.h),
        CommonCard(
          onTap: _openLanguagePicker,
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
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Center(
                  child: CommonSvgIcon(
                    AssetConstants.icLanguage,
                    size: 20.sp,
                    color: AppColors.primary,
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
                      'Report Output Language',
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                    SizedBox(height: 2.h),
                    CommonText(
                      selectedLanguage.displayLabel,
                      fontSize: 12.sp,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ],
                ),
              ),
              Icon(
                CupertinoIcons.chevron_right,
                size: 20.sp,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openLanguagePicker() {
    CommonBottomSheet.show<void>(
      title: 'Select Report Language',
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: 380.h),
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: ReportLanguage.values.length,
          separatorBuilder: (_, _) => Divider(
            height: 1.h,
            color: AppColors.border,
          ),
          itemBuilder: (context, index) {
            final language = ReportLanguage.values[index];
            final isSelected = language == selectedLanguage;

            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: CommonText(
                language.displayLabel,
                fontSize: 13.sp,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
              trailing: isSelected
                  ? Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      size: 20.sp,
                      color: AppColors.primary,
                    )
                  : null,
              onTap: () {
                onLanguageSelected(language);
                Navigator.of(context).pop();
              },
            );
          },
        ),
      ),
    );
  }
}
