import 'package:intl/intl.dart';
import 'package:json_annotation/json_annotation.dart';

import '../../common/enums/document_type.dart';
import 'ai_analysis_model.dart';

part 'medical_report_model.g.dart';

/// Application model representing an analyzed medical report or prescription.
@JsonSerializable(explicitToJson: true)
class MedicalReportModel {
  const MedicalReportModel({
    required this.id,
    required this.fileName,
    required this.mimeType,
    required this.createdAt,
    required this.analysis,
    this.fileSizeBytes,
    this.localFilePath,
  });

  final String id;

  @JsonKey(name: 'file_name')
  final String fileName;

  @JsonKey(name: 'mime_type')
  final String mimeType;

  @JsonKey(name: 'file_size_bytes')
  final int? fileSizeBytes;

  @JsonKey(name: 'local_file_path')
  final String? localFilePath;

  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  final AiAnalysisModel analysis;

  DocumentType get documentType => analysis.documentType;

  String get summary => analysis.documentSummary;

  int get highRiskMedicineCount =>
      analysis.medicines.where((medicine) => medicine.hasBodyHarmAlert).length;

  int get abnormalTestResultCount =>
      analysis.testResults.where((result) => result.isAbnormal).length;

  int get totalRiskCount => highRiskMedicineCount + abnormalTestResultCount;

  bool get hasRiskAlerts => totalRiskCount > 0;

  String get riskIndicatorLabel =>
      totalRiskCount == 1 ? '1 Risk Alert' : '$totalRiskCount Risk Alerts';

  String get riskBadgeLabel =>
      totalRiskCount == 1 ? '1 Risk' : '$totalRiskCount Risks';

  /// Meaningful report title prioritizing AI title, then extracted clinical
  /// content (medicines, test results, findings, facility), then user filename.
  String get displayTitle {
    final aiTitle = analysis.reportTitle?.trim() ?? '';
    if (aiTitle.isNotEmpty) {
      return aiTitle;
    }

    final medicineNames = analysis.medicines
        .map((m) => m.name.trim())
        .where((name) => name.isNotEmpty)
        .toList(growable: false);
    if (medicineNames.isNotEmpty) {
      if (medicineNames.length == 1) {
        return documentType == DocumentType.medicineScan
            ? medicineNames.first
            : '${medicineNames.first} Prescription';
      }
      if (medicineNames.length == 2) {
        return '${medicineNames[0]}, ${medicineNames[1]}';
      }
      return '${medicineNames[0]}, ${medicineNames[1]} +${medicineNames.length - 2}';
    }

    final testNames = analysis.testResults
        .map((t) => t.testName.trim())
        .where((name) => name.isNotEmpty)
        .toList(growable: false);
    if (testNames.isNotEmpty) {
      return testNames.length == 1
          ? '${testNames.first} Report'
          : '${testNames[0]}, ${testNames[1]}';
    }

    final firstFinding = analysis.medicalFindings
        .map((f) => f.trim())
        .firstWhere((f) => f.isNotEmpty, orElse: () => '');
    if (firstFinding.isNotEmpty) {
      return _shortenTitlePhrase(firstFinding);
    }

    final facility = analysis.patientInformation?.facility?.trim() ?? '';
    if (facility.isNotEmpty) {
      return '$facility ${documentType.label}';
    }

    final doctor = analysis.patientInformation?.doctorName?.trim() ?? '';
    if (doctor.isNotEmpty) {
      return '$doctor ${documentType.label}';
    }

    final summaryText = summary.trim();
    if (summaryText.isNotEmpty) {
      return _shortenTitlePhrase(summaryText);
    }

    final trimmedFile = fileName.trim();
    final isGeneratedTempName =
        trimmedFile.startsWith('scaled_') ||
        trimmedFile.startsWith('image_picker') ||
        RegExp(
          r'^(img|pxl|screenshot)[_-]|^\d{8,}|^[a-f0-9-]{20,}',
          caseSensitive: false,
        ).hasMatch(trimmedFile);

    if (trimmedFile.isNotEmpty && !isGeneratedTempName) {
      return trimmedFile;
    }

    return '${documentType.label} Report';
  }

  static String _shortenTitlePhrase(String raw, {int maxLength = 38}) {
    final firstSentence = raw.split(RegExp(r'[.\n]')).first.trim();
    final source = firstSentence.isNotEmpty ? firstSentence : raw.trim();
    if (source.length <= maxLength) return source;
    final clipped = source.substring(0, maxLength);
    final lastSpace = clipped.lastIndexOf(' ');
    return lastSpace > 12 ? '${clipped.substring(0, lastSpace)}...' : '$clipped...';
  }

  String get formattedCreatedAt =>
      DateFormat('MMM d, y • h:mm a').format(createdAt.toLocal());

  factory MedicalReportModel.fromJson(Map<String, dynamic> json) =>
      _$MedicalReportModelFromJson(json);

  Map<String, dynamic> toJson() => _$MedicalReportModelToJson(this);
}
