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

  /// Clean user-facing title that hides auto-generated camera/picker UUID names.
  String get displayTitle {
    final trimmed = fileName.trim();
    final isGeneratedTempName =
        trimmed.startsWith('scaled_') ||
        trimmed.startsWith('image_picker') ||
        RegExp(r'^[a-f0-9-]{20,}', caseSensitive: false).hasMatch(trimmed);

    if (trimmed.isEmpty || isGeneratedTempName) {
      return '${documentType.label} Report';
    }
    return trimmed;
  }

  String get formattedCreatedAt =>
      DateFormat('MMM d, y • h:mm a').format(createdAt.toLocal());

  factory MedicalReportModel.fromJson(Map<String, dynamic> json) =>
      _$MedicalReportModelFromJson(json);

  Map<String, dynamic> toJson() => _$MedicalReportModelToJson(this);
}
