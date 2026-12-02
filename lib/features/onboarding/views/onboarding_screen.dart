import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/widgets/common_annotated_region.dart';
import '../../../common/widgets/common_text.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../../../core/constants/asset_constants.dart';
import '../controllers/onboarding_controller.dart';
import 'widgets/onboarding_info_step.dart';
import 'widgets/onboarding_language_step.dart';

class OnboardingScreen extends GetView<OnboardingController> {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonAnnotatedRegion(
      child: CommonTopBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppDimensions.lg,
                    14.h,
                    AppDimensions.lg,
                    8.h,
                  ),
                  child: Obx(() {
                    final activeStep = controller.currentStep.value;
                    return Row(
                      children: List<Widget>.generate(
                        OnboardingController.totalSteps,
                        (index) {
                          final isFilled = index <= activeStep;
                          final isLastSegment =
                              index == OnboardingController.totalSteps - 1;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: isLastSegment ? 0 : 8.w,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusPill,
                                ),
                                child: Container(
                                  height: 5.5.h,
                                  color: AppColors.primary.withValues(
                                    alpha: 0.14,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: AnimatedFractionallySizedBox(
                                      duration: const Duration(
                                        milliseconds: 280,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      widthFactor: isFilled ? 1.0 : 0.0,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius: BorderRadius.circular(
                                            AppDimensions.radiusPill,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }),
                ),
                Expanded(
                  child: PageView(
                    controller: controller.pageController,
                    onPageChanged: controller.onPageChanged,
                    children: <Widget>[
                      Obx(
                        () => OnboardingInfoStep(
                          isActive: controller.currentStep.value == 0,
                          heroIconPath: AssetConstants.icReport,
                          title: 'Smart Medical Scan',
                          subtitle:
                              'Upload or capture any prescription, lab report, or PDF for structured AI medical insights.',
                          highlights: const <OnboardingHighlightItem>[
                            OnboardingHighlightItem(
                              iconPath: AssetConstants.icUploadMedia,
                              title: 'Camera, Gallery & PDF',
                              subtitle:
                                  'Pick photos from your device, take a quick snap, or upload PDF lab reports.',
                            ),
                            OnboardingHighlightItem(
                              iconPath: AssetConstants.icReport,
                              title: 'Duplicate Recipe Guard',
                              subtitle:
                                  'Already scanned recipes are detected locally so you save time and API calls.',
                            ),
                            OnboardingHighlightItem(
                              iconPath: AssetConstants.icRiskAlert,
                              title: 'Clear Clinical Breakdown',
                              subtitle:
                                  'Medicines, dosages, test results, precautions, and doctor questions neatly organized.',
                            ),
                          ],
                        ),
                      ),
                      Obx(
                        () => OnboardingLanguageStep(
                          selectedLanguage: controller.selectedLanguage.value,
                          onLanguageSelected: controller.selectLanguage,
                        ),
                      ),
                      Obx(
                        () => OnboardingInfoStep(
                          isActive: controller.currentStep.value == 2,
                          heroIconPath: AssetConstants.icRiskAlert,
                          heroColor: AppColors.primary,
                          title: 'Ready for Your Dashboard',
                          subtitle:
                              'Your preferences are set. Review alerts and access your full offline scan history anytime.',
                          highlights: <OnboardingHighlightItem>[
                            OnboardingHighlightItem(
                              iconPath: AssetConstants.icLanguage,
                              title: 'Output Language Ready',
                              subtitle:
                                  'Reports will be generated in ${controller.selectedLanguage.value.displayLabel}.',
                            ),
                            const OnboardingHighlightItem(
                              iconPath: AssetConstants.icRiskAlert,
                              title: 'Body Risk Indicators',
                              subtitle:
                                  'High-risk medicines and abnormal lab values are flagged right on report cards.',
                              iconColor: AppColors.error,
                              badgeColor: AppColors.errorTint,
                            ),
                            const OnboardingHighlightItem(
                              iconPath: AssetConstants.icHistory,
                              title: 'Private On-Device History',
                              subtitle:
                                  'Every analyzed report stays saved securely in your local device database.',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppDimensions.lg,
                    10.h,
                    AppDimensions.lg,
                    AppDimensions.lg,
                  ),
                  child: Obx(() {
                    final isFirst = controller.isFirstStep;
                    final isLast = controller.isLastStep;

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        _BackStepButton(
                          isEnabled: !isFirst,
                          onTap: controller.previousStep,
                        ),
                        _NextStepButton(
                          label: isLast ? 'Continue' : 'Next',
                          onTap: controller.nextStep,
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackStepButton extends StatelessWidget {
  const _BackStepButton({
    required this.isEnabled,
    required this.onTap,
  });

  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.35,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: isEnabled ? onTap : null,
          customBorder: const CircleBorder(),
          child: Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isEnabled
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : AppColors.border,
                width: 1,
              ),
            ),
            child: Icon(
              CupertinoIcons.arrow_left,
              size: 18.sp,
              color: isEnabled ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _NextStepButton extends StatelessWidget {
  const _NextStepButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 14.r,
            offset: Offset(0, 5.h),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
          ),
          padding: EdgeInsets.symmetric(horizontal: 20.w),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CommonText(
              label,
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.surface,
            ),
            SizedBox(width: 6.w),
            Icon(
              CupertinoIcons.arrow_right,
              size: 16.sp,
              color: AppColors.surface,
            ),
          ],
        ),
      ),
    );
  }
}
