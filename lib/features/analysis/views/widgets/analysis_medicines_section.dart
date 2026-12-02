import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_svg_icon.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../data/models/medicine_model.dart';
import 'analysis_detail_row.dart';

class AnalysisMedicinesSection extends StatelessWidget {
  const AnalysisMedicinesSection({
    super.key,
    required this.medicines,
  });

  final List<MedicineModel> medicines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AnalysisSectionHeading(title: 'Medicines'),
        SizedBox(height: 8.h),
        if (medicines.isEmpty)
          CommonCard(
            child: CommonText(
              'No medicines were extracted from this document.',
              fontSize: 12.sp,
              color: AppColors.textSecondary,
            ),
          )
        else
          ...medicines.map(_buildMedicineCard),
      ],
    );
  }

  Widget _buildMedicineCard(MedicineModel medicine) {
    final isHarmful = medicine.hasBodyHarmAlert;
    final details = <(String, String)>[
      if (_hasText(medicine.dosage)) ('Dosage', medicine.dosage!),
      if (_hasText(medicine.frequency)) ('Frequency', medicine.frequency!),
      if (_hasText(medicine.duration)) ('Duration', medicine.duration!),
      if (_hasText(medicine.generalUsage))
        ('General Usage', medicine.generalUsage!),
      if (_hasText(medicine.commonSideEffects))
        ('Common Side Effects', medicine.commonSideEffects!),
      if (_hasText(medicine.precautions)) ('Precautions', medicine.precautions!),
      if (_hasText(medicine.instructions))
        ('Instructions', medicine.instructions!),
    ];

    return CommonCard(
      margin: EdgeInsets.only(bottom: 10.h),
      backgroundColor: isHarmful ? AppColors.errorTint : AppColors.surface,
      borderColor: isHarmful
          ? AppColors.error.withValues(alpha: 0.6)
          : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (isHarmful) ...<Widget>[
                CommonSvgIcon(
                  AssetConstants.icRiskAlert,
                  size: 18.sp,
                  color: AppColors.error,
                ),
                SizedBox(width: 6.w),
              ],
              Expanded(
                child: CommonText(
                  medicine.name,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: isHarmful ? AppColors.error : AppColors.textPrimary,
                ),
              ),
              if (isHarmful)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.w,
                    vertical: 3.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  ),
                  child: CommonText(
                    'Body Risk Alert',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
            ],
          ),
          if (_hasText(medicine.harmWarning)) ...<Widget>[
            SizedBox(height: 8.h),
            AnalysisDetailRow(
              label: 'Potential Body Harm',
              value: medicine.harmWarning!,
              labelColor: AppColors.error,
              valueColor: AppColors.error,
              isLast: details.isEmpty,
            ),
          ],
          if (details.isNotEmpty) ...<Widget>[
            SizedBox(height: 8.h),
            ...List<Widget>.generate(details.length, (index) {
              final entry = details[index];
              return AnalysisDetailRow(
                label: entry.$1,
                value: entry.$2,
                labelColor: _labelColor(entry.$1, isHarmful),
                valueColor: _valueColor(entry.$1, isHarmful),
                isLast: index == details.length - 1,
              );
            }),
          ],
        ],
      ),
    );
  }

  Color _labelColor(String label, bool isHarmful) {
    if (isHarmful &&
        (label == 'Common Side Effects' || label == 'Precautions')) {
      return AppColors.error;
    }
    return AppColors.textPrimary;
  }

  Color _valueColor(String label, bool isHarmful) {
    if (isHarmful && label == 'Common Side Effects') {
      return AppColors.error;
    }
    return AppColors.textSecondary;
  }

  bool _hasText(String? value) => value != null && value.trim().isNotEmpty;
}
