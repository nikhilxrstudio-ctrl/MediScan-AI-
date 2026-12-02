import 'package:json_annotation/json_annotation.dart';

import '../../common/enums/document_type.dart';
import 'medicine_model.dart';
import 'patient_information_model.dart';
import 'test_result_model.dart';

part 'ai_analysis_model.g.dart';

/// Typed structured AI analysis payload returned by Google Gemini.
@JsonSerializable(explicitToJson: true)
class AiAnalysisModel {
  const AiAnalysisModel({
    this.documentType = DocumentType.other,
    this.reportTitle,
    this.documentSummary = '',
    this.patientInformation,
    this.medicines = const <MedicineModel>[],
    this.medicalFindings = const <String>[],
    this.testResults = const <TestResultModel>[],
    this.precautions = const <String>[],
    this.unclearInformation = const <String>[],
    this.doctorConsultationQuestions = const <String>[],
  });

  @JsonKey(name: 'document_type', unknownEnumValue: DocumentType.other)
  final DocumentType documentType;

  @JsonKey(name: 'report_title')
  final String? reportTitle;

  @JsonKey(name: 'document_summary')
  final String documentSummary;

  @JsonKey(name: 'patient_information')
  final PatientInformationModel? patientInformation;

  final List<MedicineModel> medicines;

  @JsonKey(name: 'medical_findings')
  final List<String> medicalFindings;

  @JsonKey(name: 'test_results')
  final List<TestResultModel> testResults;

  final List<String> precautions;

  @JsonKey(name: 'unclear_information')
  final List<String> unclearInformation;

  @JsonKey(name: 'doctor_consultation_questions')
  final List<String> doctorConsultationQuestions;

  /// Returns true when Gemini returned no meaningful clinical output.
  bool get isEmptyAnalysis =>
      (reportTitle == null || reportTitle!.trim().isEmpty) &&
      documentSummary.trim().isEmpty &&
      (patientInformation == null || patientInformation!.isEmpty) &&
      medicines.isEmpty &&
      medicalFindings.isEmpty &&
      testResults.isEmpty &&
      precautions.isEmpty &&
      unclearInformation.isEmpty &&
      doctorConsultationQuestions.isEmpty;

  factory AiAnalysisModel.fromJson(Map<String, dynamic> json) =>
      _$AiAnalysisModelFromJson(json);

  Map<String, dynamic> toJson() => _$AiAnalysisModelToJson(this);
}
