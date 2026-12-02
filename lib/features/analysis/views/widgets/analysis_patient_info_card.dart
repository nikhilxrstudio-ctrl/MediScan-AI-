import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../common/widgets/common_card.dart';
import '../../../../data/models/patient_information_model.dart';
import 'analysis_detail_row.dart';

class AnalysisPatientInfoCard extends StatelessWidget {
  const AnalysisPatientInfoCard({
    super.key,
    required this.patientInformation,
  });

  final PatientInformationModel patientInformation;

  @override
  Widget build(BuildContext context) {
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
            children: rows
                .map(
                  (entry) => AnalysisDetailRow(
                    label: entry.$1,
                    value: entry.$2,
                  ),
                )
                .toList(growable: false),
          ),
        ),
      ],
    );
  }

  bool _hasValue(String? value) => value != null && value.trim().isNotEmpty;
}
