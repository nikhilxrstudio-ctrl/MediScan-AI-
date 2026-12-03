/// Centralized SQLite database metadata, table names, and column identifiers.
abstract final class DatabaseConstants {
  static const String databaseName = 'mediscan_ai.db';
  static const int databaseVersion = 7;

  static const String medicalReportsTable = 'medical_reports';
  static const String reportMedicinesTable = 'report_medicines';
  static const String reportTestResultsTable = 'report_test_results';
}

abstract final class ReportColumns {
  static const String id = 'id';
  static const String fileName = 'file_name';
  static const String mimeType = 'mime_type';
  static const String fileSizeBytes = 'file_size_bytes';
  static const String localFilePath = 'local_file_path';
  static const String fileHash = 'file_hash';
  static const String imageHash = 'image_hash';
  static const String regionImageHash = 'region_image_hash';
  static const String extractedText = 'extracted_text';
  static const String contentFingerprint = 'content_fingerprint';
  static const String outputLanguage = 'output_language';
  static const String documentType = 'document_type';
  static const String reportTitle = 'report_title';
  static const String documentSummary = 'document_summary';
  static const String patientName = 'patient_name';
  static const String patientAge = 'patient_age';
  static const String patientGender = 'patient_gender';
  static const String visitDate = 'visit_date';
  static const String doctorName = 'doctor_name';
  static const String facility = 'facility';
  static const String nextCheckupDate = 'next_checkup_date';
  static const String contactNumber = 'contact_number';
  static const String medicalFindingsJson = 'medical_findings_json';
  static const String precautionsJson = 'precautions_json';
  static const String unclearInformationJson = 'unclear_information_json';
  static const String consultationQuestionsJson = 'consultation_questions_json';
  static const String createdAt = 'created_at';
}

abstract final class MedicineColumns {
  static const String id = 'id';
  static const String reportId = 'report_id';
  static const String sortOrder = 'sort_order';
  static const String name = 'name';
  static const String dosage = 'dosage';
  static const String frequency = 'frequency';
  static const String duration = 'duration';
  static const String generalUsage = 'general_usage';
  static const String commonSideEffects = 'common_side_effects';
  static const String precautions = 'precautions';
  static const String instructions = 'instructions';
  static const String isHighRisk = 'is_high_risk';
  static const String harmWarning = 'harm_warning';
  static const String medicineForm = 'medicine_form';
  static const String activeIngredients = 'active_ingredients';
  static const String purpose = 'purpose';
  static const String treatedIssues = 'treated_issues';
  static const String howToUse = 'how_to_use';
  static const String applicationArea = 'application_area';
}

abstract final class TestResultColumns {
  static const String id = 'id';
  static const String reportId = 'report_id';
  static const String sortOrder = 'sort_order';
  static const String testName = 'test_name';
  static const String value = 'value';
  static const String unit = 'unit';
  static const String referenceRange = 'reference_range';
  static const String status = 'status';
  static const String notes = 'notes';
}
