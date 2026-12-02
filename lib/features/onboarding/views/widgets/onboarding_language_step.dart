import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/enums/report_language.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_svg_icon.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';

/// Step 2 of onboarding: allows choosing the report output language upfront so
/// the user arrives on the dashboard already configured.
class OnboardingLanguageStep extends StatelessWidget {
  const OnboardingLanguageStep({
    super.key,
    required this.selectedLanguage,
    required this.onLanguageSelected,
  });

  final ReportLanguage selectedLanguage;
  final ValueChanged<ReportLanguage> onLanguageSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: AppDimensions.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              children: <Widget>[
                SizedBox(height: 8.h),
                Container(
                  width: 68.w,
                  height: 68.w,
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: CommonSvgIcon(
                      AssetConstants.icLanguage,
                      size: 32.sp,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                CommonText(
                  'Report Language',
                  fontSize: 21.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  isStylish: true,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 6.h),
                CommonText(
                  'Choose your preferred report output language before entering your dashboard.',
                  fontSize: 12.5.sp,
                  color: AppColors.textSecondary,
                  textAlign: TextAlign.center,
                  height: 1.45,
                ),
                SizedBox(height: 18.h),
                Expanded(
                  child: CommonCard(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDimensions.md,
                      vertical: AppDimensions.sm,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List<Widget>.generate(
                        ReportLanguage.values.length,
                        (index) {
                          final language = ReportLanguage.values[index];
                          final isSelected = language == selectedLanguage;
                          final isLast =
                              index == ReportLanguage.values.length - 1;

                          return Column(
                            children: <Widget>[
                              InkWell(
                                onTap: () => onLanguageSelected(language),
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusSm,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6.w,
                                    vertical: 11.h,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: CommonText(
                                          language.displayLabel,
                                          fontSize: 13.sp,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      if (isSelected)
                                        Icon(
                                          CupertinoIcons.checkmark_circle_fill,
                                          size: 20.sp,
                                          color: AppColors.primary,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              if (!isLast)
                                Divider(height: 1.h, color: AppColors.border),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 8.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
