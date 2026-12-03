import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/enums/app_status.dart';
import '../../../common/widgets/common_app_bar.dart';
import '../../../common/widgets/common_empty_widget.dart';
import '../../../common/widgets/common_error_widget.dart';
import '../../../common/widgets/common_loader.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../../../core/constants/asset_constants.dart';
import '../controllers/analysis_controller.dart';
import 'widgets/analysis_bottom_action_bar.dart';
import 'widgets/analysis_list_section.dart';
import 'widgets/analysis_medicines_section.dart';
import 'widgets/analysis_patient_info_card.dart';
import 'widgets/analysis_summary_card.dart';
import 'widgets/analysis_test_results_section.dart';

class AnalysisScreen extends GetView<AnalysisController> {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonTopBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Obx(
            () => CommonCollapsibleAppBar(
              title: 'Analysis Result',
              showBackButton: true,
              isCollapsed:
                  controller.showCollapsedTitle.value ||
                  !controller.status.value.isSuccess,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Obx(() {
            switch (controller.status.value) {
              case AppStatus.initial:
              case AppStatus.loading:
                return const CommonLoader(message: 'Loading analysis...');
              case AppStatus.error:
                return CommonErrorWidget(
                  message: controller.errorMessage.value,
                  onRetry: Get.back<void>,
                  retryLabel: 'Go Back',
                );
              case AppStatus.empty:
                return CommonEmptyWidget(
                  title: 'No Analysis Data',
                  message:
                      'No readable analysis details were found for this report.',
                  svgIconPath: AssetConstants.icReport,
                  actionTitle: 'Go Back',
                  onAction: Get.back<void>,
                );
              case AppStatus.success:
                final report = controller.report.value;
                if (report == null) {
                  return const SizedBox.shrink();
                }
                final patientInfo = controller.patientInformation;
                final isMedicineScan = controller.isMedicineScan;
                return ListView(
                  controller: controller.scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    AppDimensions.lg,
                    4.h,
                    AppDimensions.lg,
                    AppDimensions.lg,
                  ),
                  children: <Widget>[
                    CommonPageTitleHeader(
                      title: isMedicineScan ? 'Medicine Details' : 'Analysis Result',
                      subtitle: isMedicineScan
                          ? 'Purpose, treated issues, usage guide, body area & side effects'
                          : 'AI-extracted medicines, findings & precautions',
                      isCollapsed: controller.showCollapsedTitle.value,
                    ),
                    SizedBox(height: 18.h),
                    AnalysisSummaryCard(report: report),
                    if (patientInfo != null &&
                        !patientInfo.isEmpty) ...<Widget>[
                      SizedBox(height: 18.h),
                      AnalysisPatientInfoCard(
                        patientInformation: patientInfo,
                        referenceDate: report.createdAt,
                      ),
                    ],
                    SizedBox(height: 18.h),
                    AnalysisMedicinesSection(
                      medicines: controller.medicines,
                      isMedicineScan: isMedicineScan,
                    ),
                    SizedBox(height: 18.h),
                    AnalysisTestResultsSection(
                      testResults: controller.testResults,
                    ),
                    if (controller.testResults.isNotEmpty)
                      SizedBox(height: 18.h),
                    AnalysisListSection(
                      title: isMedicineScan
                          ? 'Packaging & Label Notes'
                          : 'Medical Findings',
                      items: controller.medicalFindings,
                      accentColor: AppColors.primary,
                    ),
                    if (controller.medicalFindings.isNotEmpty)
                      SizedBox(height: 18.h),
                    AnalysisListSection(
                      title: 'Precautions',
                      items: controller.precautions,
                      emptyMessage: 'No specific precautions listed.',
                      accentColor: AppColors.warning,
                    ),
                    if (!isMedicineScan ||
                        controller.unclearInformation.isNotEmpty) ...<Widget>[
                      SizedBox(height: 18.h),
                      AnalysisListSection(
                        title: 'Unclear Information',
                        items: controller.unclearInformation,
                        emptyMessage: 'No unclear sections flagged.',
                        accentColor: AppColors.error,
                        backgroundColor: controller.unclearInformation.isNotEmpty
                            ? AppColors.warningTint
                            : AppColors.surface,
                      ),
                    ],
                    if (controller.consultationQuestions.isNotEmpty) ...<Widget>[
                      SizedBox(height: 18.h),
                      AnalysisListSection(
                        title: 'Questions for Your Doctor',
                        items: controller.consultationQuestions,
                        accentColor: AppColors.secondary,
                      ),
                    ],
                  ],
                );
            }
          }),
        ),
        bottomNavigationBar: Obx(() {
          if (!controller.status.value.isSuccess ||
              !controller.hasBottomActions) {
            return const SizedBox.shrink();
          }

          return AnalysisBottomActionBar(
            nextCheckupLabel: controller.formattedNextCheckupDate.isNotEmpty
                ? controller.formattedNextCheckupDate
                : controller.rawNextCheckupDate,
            contactNumber: controller.contactNumber,
            onSetReminder: controller.hasNextCheckupReminder
                ? () => _handleReminderTap(context)
                : null,
            onCall: controller.hasContactCallAction
                ? () => _handleCallTap(context)
                : null,
          );
        }),
      ),
    );
  }

  Future<void> _handleReminderTap(BuildContext context) async {
    final opened = await controller.openCheckupReminder();
    if (!opened && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('No calendar app was found to add this reminder.'),
        ),
      );
    }
  }

  Future<void> _handleCallTap(BuildContext context) async {
    final opened = await controller.callContactNumber();
    if (!opened && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Unable to open the phone dialer on this device.'),
        ),
      );
    }
  }
}
