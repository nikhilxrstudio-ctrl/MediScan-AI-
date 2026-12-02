import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../common/widgets/common_card.dart';
import '../../../../core/utils/checkup_date_utils.dart';
import '../../../../data/models/patient_information_model.dart';
import 'analysis_detail_row.dart';

class AnalysisPatientInfoCard extends StatelessWidget {
  const AnalysisPatientInfoCard({
    super.key,
    required this.patientInformation,
    this.referenceDate,
  });

  final PatientInformationModel patientInformation;
  final DateTime? referenceDate;

  @override
  Widget build(BuildContext context) {
    final formattedCheckup = _hasValue(patientInformation.nextCheckupDate)
        ? CheckupDateUtils.formatCheckupDate(
            patientInformation.nextCheckupDate,
            referenceDate: referenceDate,
          )
        : '';

    final rows = <(String, String)>[
      if (_hasValue(patientInformation.name))
        ('Patient', patientInformation.name!),
      if (_hasValue(patientInformation.age)) ('Age', patientInformation.age!),
      if (_hasValue(patientInformation.gender))
        ('Gender', patientInformation.gender!),
      if (_hasValue(patientInformation.visitDate))
        ('Visit Date', patientInformation.visitDate!),
      if (_hasValue(patientInformation.doctorName))
        ('Doctor', patientInformation.doctorName!),
      if (_hasValue(patientInformation.facility))
        ('Facility', patientInformation.facility!),
      if (formattedCheckup.isNotEmpty) ('Next Checkup', formattedCheckup),
      if (_hasValue(patientInformation.contactNumber))
        ('Contact Number', patientInformation.contactNumber!),
    ];

    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AnalysisSectionHeading(title: 'Patient Information'),
        SizedBox(height: 8.h),
        CommonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List<Widget>.generate(
              rows.length,
              (index) => AnalysisDetailRow(
                label: rows[index].$1,
                value: rows[index].$2,
                isLast: index == rows.length - 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool _hasValue(String? value) => value != null && value.trim().isNotEmpty;
}
