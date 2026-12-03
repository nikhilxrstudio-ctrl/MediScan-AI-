import 'package:json_annotation/json_annotation.dart';

/// Supported medical document classifications returned by the backend AI service.
@JsonEnum(valueField: 'value')
enum DocumentType {
  prescription('prescription', 'Prescription'),
  labReport('lab_report', 'Lab Report'),
  dischargeSummary('discharge_summary', 'Discharge Summary'),
  radiologyReport('radiology_report', 'Radiology Report'),
  medicineScan('medicine_scan', 'Medicine Scan'),
  other('other', 'Medical Document');

  const DocumentType(this.value, this.label);

  final String value;
  final String label;

  static DocumentType fromValue(String? rawValue) {
    if (rawValue == null || rawValue.trim().isEmpty) {
      return DocumentType.other;
    }
    final normalized = rawValue.trim().toLowerCase();
    for (final type in DocumentType.values) {
      if (type.value == normalized) {
        return type;
      }
    }
    return DocumentType.other;
  }
}
