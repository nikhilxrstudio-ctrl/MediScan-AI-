import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../common/enums/document_type.dart';
import '../../common/enums/report_language.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_constants.dart';
import '../../core/utils/duplicate_matcher.dart';
import '../../core/utils/image_hash_utils.dart';
import '../../core/utils/logger.dart';
import '../../core/utils/recipe_fingerprint_utils.dart';
import '../models/ai_analysis_model.dart';
import '../models/medical_report_model.dart';
import '../models/medicine_model.dart';
import '../models/patient_information_model.dart';
import '../models/test_result_model.dart';

/// Handles local SQLite persistence and relational mapping for medical reports.
class LocalReportService {
  LocalReportService({required AppDatabase appDatabase})
    : _appDatabase = appDatabase;

  final AppDatabase _appDatabase;

  Database get _db => _appDatabase.database;

  /// Persists a [MedicalReportModel] and its medicines/test results atomically.
  Future<void> saveReport(
    MedicalReportModel report, {
    ReportLanguage outputLanguage = ReportLanguage.english,
    String? fileHash,
    String? imageHash,
    String? regionImageHash,
    String? extractedText,
    String? contentFingerprint,
  }) async {
    await _db.transaction((txn) async {
      await txn.insert(
        DatabaseConstants.medicalReportsTable,
        _toReportRow(
          report,
          outputLanguage: outputLanguage,
          fileHash: fileHash,
          imageHash: imageHash,
          regionImageHash: regionImageHash,
          extractedText: extractedText,
          contentFingerprint: contentFingerprint,
        ),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await txn.delete(
        DatabaseConstants.reportMedicinesTable,
        where: '${MedicineColumns.reportId} = ?',
        whereArgs: <Object?>[report.id],
      );
      for (var i = 0; i < report.analysis.medicines.length; i++) {
        await txn.insert(
          DatabaseConstants.reportMedicinesTable,
          _toMedicineRow(report.id, i, report.analysis.medicines[i]),
        );
      }

      await txn.delete(
        DatabaseConstants.reportTestResultsTable,
        where: '${TestResultColumns.reportId} = ?',
        whereArgs: <Object?>[report.id],
      );
      for (var i = 0; i < report.analysis.testResults.length; i++) {
        await txn.insert(
          DatabaseConstants.reportTestResultsTable,
          _toTestResultRow(report.id, i, report.analysis.testResults[i]),
        );
      }
    });
  }

  /// Loads all persisted reports sorted newest-first using batched queries.
  Future<List<MedicalReportModel>> getAllReports({
    ReportLanguage? outputLanguage,
  }) async {
    final reportRows = await _db.query(
      DatabaseConstants.medicalReportsTable,
      where: outputLanguage != null ? '${ReportColumns.outputLanguage} = ?' : null,
      whereArgs:
          outputLanguage != null ? <Object?>[outputLanguage.code] : null,
      orderBy: '${ReportColumns.createdAt} DESC',
    );
    if (reportRows.isEmpty) {
      return const <MedicalReportModel>[];
    }

    final medicineRows = await _db.query(
      DatabaseConstants.reportMedicinesTable,
      orderBy: '${MedicineColumns.sortOrder} ASC, ${MedicineColumns.id} ASC',
    );
    final testResultRows = await _db.query(
      DatabaseConstants.reportTestResultsTable,
      orderBy:
          '${TestResultColumns.sortOrder} ASC, ${TestResultColumns.id} ASC',
    );

    final medicinesByReport = _groupByReportId(
      medicineRows,
      MedicineColumns.reportId,
      _fromMedicineRow,
    );
    final resultsByReport = _groupByReportId(
      testResultRows,
      TestResultColumns.reportId,
      _fromTestResultRow,
    );

    return reportRows
        .map((row) {
          final reportId = row[ReportColumns.id] as String;
          return _fromReportRow(
            row,
            medicines: medicinesByReport[reportId] ?? const <MedicineModel>[],
            testResults:
                resultsByReport[reportId] ?? const <TestResultModel>[],
          );
        })
        .toList(growable: false);
  }

  Future<MedicalReportModel?> getReportById(String reportId) async {
    final reportRows = await _db.query(
      DatabaseConstants.medicalReportsTable,
      where: '${ReportColumns.id} = ?',
      whereArgs: <Object?>[reportId],
      limit: 1,
    );
    if (reportRows.isEmpty) {
      return null;
    }

    return _hydrateSingleReport(reportRows.first);
  }

  /// Finds an already-analyzed report in [outputLanguage] before calling AI,
  /// prioritizing extracted recipe content over visual region hashes.
  Future<MedicalReportModel?> findDuplicateReport({
    required String fileHash,
    required ReportLanguage outputLanguage,
    String? imageHash,
    String? regionImageHash,
    String? extractedText,
    String? contentFingerprint,
  }) async {
    final exactRows = await _db.query(
      DatabaseConstants.medicalReportsTable,
      where:
          '${ReportColumns.fileHash} = ? AND ${ReportColumns.outputLanguage} = ?',
      whereArgs: <Object?>[fileHash, outputLanguage.code],
      orderBy: '${ReportColumns.createdAt} DESC',
      limit: 1,
    );
    if (exactRows.isNotEmpty) {
      AppLogger.info('Duplicate matched by exact file_hash', tag: 'Duplicate');
      return _hydrateSingleReport(exactRows.first);
    }

    if (contentFingerprint != null && contentFingerprint.isNotEmpty) {
      final fingerprintRows = await _db.query(
        DatabaseConstants.medicalReportsTable,
        where:
            '${ReportColumns.contentFingerprint} = ? AND ${ReportColumns.outputLanguage} = ?',
        whereArgs: <Object?>[contentFingerprint, outputLanguage.code],
        orderBy: '${ReportColumns.createdAt} DESC',
        limit: 1,
      );
      if (fingerprintRows.isNotEmpty) {
        AppLogger.info(
          'Duplicate matched by exact recipe content_fingerprint',
          tag: 'Duplicate',
        );
        return _hydrateSingleReport(fingerprintRows.first);
      }
    }

    final candidateRows = await _db.query(
      DatabaseConstants.medicalReportsTable,
      where: '${ReportColumns.outputLanguage} = ?',
      whereArgs: <Object?>[outputLanguage.code],
      orderBy: '${ReportColumns.createdAt} DESC',
    );
    if (candidateRows.isEmpty) {
      return null;
    }

    final incomingSig = RecipeFingerprintUtils.extractSignature(extractedText);
    final savedReports = await getAllReports(outputLanguage: outputLanguage);
    final reportsById = <String, MedicalReportModel>{
      for (final r in savedReports) r.id: r,
    };

    if (incomingSig.hasReliableText || incomingSig.distinctiveTokens.length >= 2) {
      for (final row in candidateRows) {
        final reportId = row[ReportColumns.id] as String;
        final savedReport = reportsById[reportId];
        final savedOcrText = row[ReportColumns.extractedText] as String?;
        final savedOcrSig = RecipeFingerprintUtils.extractSignature(savedOcrText);

        if (savedOcrSig.hasReliableText &&
            RecipeFingerprintUtils.areSameRecipeContent(
              incomingSig,
              savedOcrSig,
            )) {
          AppLogger.info(
            'Duplicate matched by extracted OCR recipe content',
            tag: 'Duplicate',
          );
          return savedReport ?? _hydrateSingleReport(row);
        }

        if (savedReport != null) {
          final structuredSig = RecipeFingerprintUtils.buildSignatureFromReport(
            savedReport,
          );
          if (structuredSig.hasReliableText &&
              RecipeFingerprintUtils.areSameRecipeContent(
                incomingSig,
                structuredSig,
              )) {
            AppLogger.info(
              'Duplicate matched by extracted OCR vs structured report content',
              tag: 'Duplicate',
            );
            return savedReport;
          }
        }
      }
    }

    // Fallback to cropped document-region visual hash ONLY when OCR content is
    // sparse on either scan (e.g. purely cursive handwritten/non-Latin notes)
    // and extracted text does not contradict.
    Map<String, Object?>? bestRegionRow;
    var bestRegionDistance = ImageHashUtils.regionSimilarityThreshold + 1;

    for (final row in candidateRows) {
      final reportId = row[ReportColumns.id] as String;
      final savedReport = reportsById[reportId];
      final savedOcrSig = RecipeFingerprintUtils.extractSignature(
        row[ReportColumns.extractedText] as String?,
      );
      final savedClinicalSig = savedReport != null
          ? RecipeFingerprintUtils.buildSignatureFromReport(savedReport)
          : RecipeContentSignature.empty;

      if (RecipeFingerprintUtils.areContentsConflicting(
            incomingSig,
            savedOcrSig,
          ) ||
          RecipeFingerprintUtils.areContentsConflicting(
            incomingSig,
            savedClinicalSig,
          )) {
        continue;
      }

      if (incomingSig.hasReliableText && savedOcrSig.hasReliableText) {
        // Both scans yielded rich text and did not match above -> distinct recipes.
        continue;
      }

      final savedRegionHash = row[ReportColumns.regionImageHash] as String?;
      if (regionImageHash != null && savedRegionHash != null) {
        final distance = ImageHashUtils.hammingDistance(
          regionImageHash,
          savedRegionHash,
        );
        if (distance < bestRegionDistance) {
          bestRegionDistance = distance;
          bestRegionRow = row;
        }
        continue;
      }

      // Legacy compatibility with pre-v4 full-frame hashes when neither scan has
      // region hashes or sufficient OCR text (uses stricter threshold).
      final savedLegacyHash = row[ReportColumns.imageHash] as String?;
      final comparableHash = regionImageHash ?? imageHash;
      if (comparableHash != null && savedLegacyHash != null) {
        final distance = ImageHashUtils.hammingDistance(
          comparableHash,
          savedLegacyHash,
        );
        if (distance <= 8 && distance < bestRegionDistance) {
          bestRegionDistance = distance;
          bestRegionRow = row;
        }
      }
    }

    if (bestRegionRow != null) {
      AppLogger.info(
        'Duplicate matched by cropped recipe-region hash (distance=$bestRegionDistance)',
        tag: 'Duplicate',
      );
      return _hydrateSingleReport(bestRegionRow);
    }
    return null;
  }

  /// Fallback clinical-content duplicate check for retaken camera photos with
  /// different framing/angles using fuzzy medicine, dosage, and test matching.
  Future<MedicalReportModel?> findContentDuplicateReport({
    required AiAnalysisModel analysis,
    required ReportLanguage outputLanguage,
  }) async {
    final reports = await getAllReports(outputLanguage: outputLanguage);
    for (final report in reports) {
      if (DuplicateMatcher.isSameClinicalDocument(analysis, report.analysis)) {
        AppLogger.info(
          'Duplicate matched by clinical content similarity',
          tag: 'Duplicate',
        );
        return report;
      }
    }
    return null;
  }

  Future<MedicalReportModel> _hydrateSingleReport(
    Map<String, Object?> row,
  ) async {
    final reportId = row[ReportColumns.id] as String;
    final medicineRows = await _db.query(
      DatabaseConstants.reportMedicinesTable,
      where: '${MedicineColumns.reportId} = ?',
      whereArgs: <Object?>[reportId],
      orderBy: '${MedicineColumns.sortOrder} ASC, ${MedicineColumns.id} ASC',
    );
    final testResultRows = await _db.query(
      DatabaseConstants.reportTestResultsTable,
      where: '${TestResultColumns.reportId} = ?',
      whereArgs: <Object?>[reportId],
      orderBy:
          '${TestResultColumns.sortOrder} ASC, ${TestResultColumns.id} ASC',
    );

    return _fromReportRow(
      row,
      medicines: medicineRows.map(_fromMedicineRow).toList(growable: false),
      testResults:
          testResultRows.map(_fromTestResultRow).toList(growable: false),
    );
  }

  Future<void> deleteReport(String reportId) async {
    await _db.delete(
      DatabaseConstants.medicalReportsTable,
      where: '${ReportColumns.id} = ?',
      whereArgs: <Object?>[reportId],
    );
  }

  Future<void> clearAllReports() async {
    await _db.delete(DatabaseConstants.medicalReportsTable);
  }

  Map<String, List<T>> _groupByReportId<T>(
    List<Map<String, Object?>> rows,
    String reportIdColumn,
    T Function(Map<String, Object?> row) mapper,
  ) {
    final grouped = <String, List<T>>{};
    for (final row in rows) {
      final reportId = row[reportIdColumn] as String?;
      if (reportId == null) continue;
      grouped.putIfAbsent(reportId, () => <T>[]).add(mapper(row));
    }
    return grouped;
  }

  Map<String, Object?> _toReportRow(
    MedicalReportModel report, {
    required ReportLanguage outputLanguage,
    String? fileHash,
    String? imageHash,
    String? regionImageHash,
    String? extractedText,
    String? contentFingerprint,
  }) {
    final patient = report.analysis.patientInformation;
    return <String, Object?>{
      ReportColumns.id: report.id,
      ReportColumns.fileName: report.fileName,
      ReportColumns.mimeType: report.mimeType,
      ReportColumns.fileSizeBytes: report.fileSizeBytes,
      ReportColumns.localFilePath: report.localFilePath,
      ReportColumns.fileHash: fileHash,
      ReportColumns.imageHash: imageHash,
      ReportColumns.regionImageHash: regionImageHash,
      ReportColumns.extractedText: extractedText,
      ReportColumns.contentFingerprint: contentFingerprint,
      ReportColumns.outputLanguage: outputLanguage.code,
      ReportColumns.documentType: report.analysis.documentType.value,
      ReportColumns.reportTitle: report.analysis.reportTitle,
      ReportColumns.documentSummary: report.analysis.documentSummary,
      ReportColumns.patientName: patient?.name,
      ReportColumns.patientAge: patient?.age,
      ReportColumns.patientGender: patient?.gender,
      ReportColumns.visitDate: patient?.visitDate,
      ReportColumns.doctorName: patient?.doctorName,
      ReportColumns.facility: patient?.facility,
      ReportColumns.nextCheckupDate: patient?.nextCheckupDate,
      ReportColumns.contactNumber: patient?.contactNumber,
      ReportColumns.medicalFindingsJson: jsonEncode(
        report.analysis.medicalFindings,
      ),
      ReportColumns.precautionsJson: jsonEncode(report.analysis.precautions),
      ReportColumns.unclearInformationJson: jsonEncode(
        report.analysis.unclearInformation,
      ),
      ReportColumns.consultationQuestionsJson: jsonEncode(
        report.analysis.doctorConsultationQuestions,
      ),
      ReportColumns.createdAt: report.createdAt.toUtc().millisecondsSinceEpoch,
    };
  }

  Map<String, Object?> _toMedicineRow(
    String reportId,
    int sortOrder,
    MedicineModel medicine,
  ) {
    return <String, Object?>{
      MedicineColumns.reportId: reportId,
      MedicineColumns.sortOrder: sortOrder,
      MedicineColumns.name: medicine.name,
      MedicineColumns.dosage: medicine.dosage,
      MedicineColumns.frequency: medicine.frequency,
      MedicineColumns.duration: medicine.duration,
      MedicineColumns.generalUsage: medicine.generalUsage,
      MedicineColumns.commonSideEffects: medicine.commonSideEffects,
      MedicineColumns.precautions: medicine.precautions,
      MedicineColumns.instructions: medicine.instructions,
      MedicineColumns.isHighRisk: medicine.isHighRisk ? 1 : 0,
      MedicineColumns.harmWarning: medicine.harmWarning,
      MedicineColumns.medicineForm: medicine.medicineForm,
      MedicineColumns.activeIngredients: medicine.activeIngredients,
      MedicineColumns.purpose: medicine.purpose,
      MedicineColumns.treatedIssues: medicine.treatedIssues,
      MedicineColumns.howToUse: medicine.howToUse,
      MedicineColumns.applicationArea: medicine.applicationArea,
    };
  }

  Map<String, Object?> _toTestResultRow(
    String reportId,
    int sortOrder,
    TestResultModel result,
  ) {
    return <String, Object?>{
      TestResultColumns.reportId: reportId,
      TestResultColumns.sortOrder: sortOrder,
      TestResultColumns.testName: result.testName,
      TestResultColumns.value: result.value,
      TestResultColumns.unit: result.unit,
      TestResultColumns.referenceRange: result.referenceRange,
      TestResultColumns.status: result.status,
      TestResultColumns.notes: result.notes,
    };
  }

  MedicalReportModel _fromReportRow(
    Map<String, Object?> row, {
    required List<MedicineModel> medicines,
    required List<TestResultModel> testResults,
  }) {
    final patient = PatientInformationModel(
      name: row[ReportColumns.patientName] as String?,
      age: row[ReportColumns.patientAge] as String?,
      gender: row[ReportColumns.patientGender] as String?,
      visitDate: row[ReportColumns.visitDate] as String?,
      doctorName: row[ReportColumns.doctorName] as String?,
      facility: row[ReportColumns.facility] as String?,
      nextCheckupDate: row[ReportColumns.nextCheckupDate] as String?,
      contactNumber: row[ReportColumns.contactNumber] as String?,
    );

    final createdAtMs = row[ReportColumns.createdAt] as int? ?? 0;

    return MedicalReportModel(
      id: row[ReportColumns.id] as String,
      fileName: row[ReportColumns.fileName] as String,
      mimeType: row[ReportColumns.mimeType] as String,
      fileSizeBytes: row[ReportColumns.fileSizeBytes] as int?,
      localFilePath: row[ReportColumns.localFilePath] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        createdAtMs,
        isUtc: true,
      ).toLocal(),
      analysis: AiAnalysisModel(
        documentType: DocumentType.fromValue(
          row[ReportColumns.documentType] as String?,
        ),
        reportTitle: row[ReportColumns.reportTitle] as String?,
        documentSummary: row[ReportColumns.documentSummary] as String? ?? '',
        patientInformation: patient.isEmpty ? null : patient,
        medicines: medicines,
        medicalFindings: _decodeStringList(
          row[ReportColumns.medicalFindingsJson] as String?,
        ),
        testResults: testResults,
        precautions: _decodeStringList(
          row[ReportColumns.precautionsJson] as String?,
        ),
        unclearInformation: _decodeStringList(
          row[ReportColumns.unclearInformationJson] as String?,
        ),
        doctorConsultationQuestions: _decodeStringList(
          row[ReportColumns.consultationQuestionsJson] as String?,
        ),
      ),
    );
  }

  MedicineModel _fromMedicineRow(Map<String, Object?> row) {
    return MedicineModel(
      name: row[MedicineColumns.name] as String? ?? '',
      dosage: row[MedicineColumns.dosage] as String?,
      frequency: row[MedicineColumns.frequency] as String?,
      duration: row[MedicineColumns.duration] as String?,
      generalUsage: row[MedicineColumns.generalUsage] as String?,
      commonSideEffects: row[MedicineColumns.commonSideEffects] as String?,
      precautions: row[MedicineColumns.precautions] as String?,
      instructions: row[MedicineColumns.instructions] as String?,
      isHighRisk: (row[MedicineColumns.isHighRisk] as int? ?? 0) == 1,
      harmWarning: row[MedicineColumns.harmWarning] as String?,
      medicineForm: row[MedicineColumns.medicineForm] as String?,
      activeIngredients: row[MedicineColumns.activeIngredients] as String?,
      purpose: row[MedicineColumns.purpose] as String?,
      treatedIssues: row[MedicineColumns.treatedIssues] as String?,
      howToUse: row[MedicineColumns.howToUse] as String?,
      applicationArea: row[MedicineColumns.applicationArea] as String?,
    );
  }

  TestResultModel _fromTestResultRow(Map<String, Object?> row) {
    return TestResultModel(
      testName: row[TestResultColumns.testName] as String? ?? '',
      value: row[TestResultColumns.value] as String? ?? '',
      unit: row[TestResultColumns.unit] as String?,
      referenceRange: row[TestResultColumns.referenceRange] as String?,
      status: row[TestResultColumns.status] as String?,
      notes: row[TestResultColumns.notes] as String?,
    );
  }

  List<String> _decodeStringList(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return const <String>[];
    }
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List<dynamic>) {
        return decoded.whereType<String>().toList(growable: false);
      }
    } on FormatException {
      return const <String>[];
    }
    return const <String>[];
  }
}
