import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../../common/enums/report_language.dart';
import '../../common/enums/upload_scan_mode.dart';
import '../../core/config/ai_config.dart';
import '../../core/network/api_exceptions.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/file_utils.dart';
import '../../core/utils/logger.dart';
import '../../core/utils/validators.dart';
import '../models/daily_usage_quota.dart';
import '../models/medical_report_model.dart';
import '../services/ai_service.dart';
import '../services/document_extraction_service.dart';
import '../services/local_report_service.dart';

/// Result returned after checking duplicates and analyzing a medical document.
class AnalyzeDocumentOutcome {
  const AnalyzeDocumentOutcome({
    required this.report,
    required this.isDuplicate,
  });

  final MedicalReportModel report;
  final bool isDuplicate;
}

/// Coordinates document validation, direct Gemini AI analysis, report output
/// language preferences, and local SQLite persistence.
class MedicalReportRepository {
  MedicalReportRepository({
    required AiService aiService,
    LocalReportService? localReportService,
    StorageService? storageService,
    DocumentExtractionService? documentExtractionService,
    Uuid? uuid,
  }) : _aiService = aiService,
       _localReportService = localReportService,
       _storageService = storageService,
       _documentExtractionService =
           documentExtractionService ?? DocumentExtractionService(),
       _uuid = uuid ?? const Uuid();

  final AiService _aiService;
  final LocalReportService? _localReportService;
  final StorageService? _storageService;
  final DocumentExtractionService _documentExtractionService;
  final Uuid _uuid;
  final List<MedicalReportModel> _fallbackReports = <MedicalReportModel>[];
  final RxInt reportsVersion = 0.obs;
  final RxInt usageVersion = 0.obs;

  String? _fallbackQuotaDate;
  int _fallbackReportCount = 0;
  int _fallbackMedicineCount = 0;

  DailyUsageQuota getDailyUsageQuota() {
    final storage = _storageService;
    if (storage != null) {
      return storage.getDailyUsageQuota();
    }
    return _readFallbackQuota();
  }

  bool canScanReportToday() => !getDailyUsageQuota().hasReachedReportLimit;

  bool canScanMedicineToday() => !getDailyUsageQuota().hasReachedMedicineLimit;

  DailyUsageQuota _readFallbackQuota() {
    final now = DateTime.now().toLocal();
    final todayKey =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    if (_fallbackQuotaDate != todayKey) {
      _fallbackQuotaDate = todayKey;
      _fallbackReportCount = 0;
      _fallbackMedicineCount = 0;
    }
    return DailyUsageQuota(
      reportUsed: _fallbackReportCount,
      medicineUsed: _fallbackMedicineCount,
      nextResetAt: DateTime(now.year, now.month, now.day + 1),
    );
  }

  Future<void> _recordDailyScan(UploadScanMode mode) async {
    final storage = _storageService;
    if (storage != null) {
      await storage.incrementDailyScanCount(mode);
    } else {
      _readFallbackQuota();
      switch (mode) {
        case UploadScanMode.report:
          _fallbackReportCount++;
        case UploadScanMode.medicine:
          _fallbackMedicineCount++;
      }
    }
    usageVersion.value++;
  }

  ReportLanguage getSelectedReportLanguage() {
    return _storageService?.getReportLanguage() ?? ReportLanguage.english;
  }

  Future<void> setSelectedReportLanguage(ReportLanguage language) async {
    await _storageService?.setReportLanguage(language);
  }

  String? _resolveApiKey() {
    if (AiConfig.usesProxy) return null;
    return AiConfig.resolveApiKey(_storageService?.getGeminiApiKey());
  }

  bool hasConfiguredGeminiApiKey() =>
      AiConfig.usesProxy || (_resolveApiKey()?.isNotEmpty ?? false);

  /// Pre-AI duplicate check extracting recipe text & document region locally
  /// (plus exact file SHA-256) before calling Gemini AI.
  Future<MedicalReportModel?> findExistingReportForFile({
    required String filePath,
    ReportLanguage? outputLanguage,
  }) async {
    final validationError = await Validators.validateMedicalFile(filePath);
    if (validationError != null) {
      return null;
    }

    final fileHash = await FileUtils.computeSha256(filePath);
    final extracted = await _documentExtractionService.extract(filePath);
    final targetLanguage = outputLanguage ?? getSelectedReportLanguage();

    if (_localReportService != null) {
      return _localReportService.findDuplicateReport(
        fileHash: fileHash,
        regionImageHash: extracted.regionImageHash,
        extractedText: extracted.compactRawText,
        contentFingerprint: extracted.signature.contentHash,
        outputLanguage: targetLanguage,
      );
    }
    return null;
  }

  /// Checks pre-AI recipe content & file duplicates first; if none match,
  /// calls Gemini AI and also verifies clinical content uniqueness before saving.
  Future<AnalyzeDocumentOutcome> analyzeDocumentWithDuplicateCheck({
    required String filePath,
    ReportLanguage? outputLanguage,
    ProgressCallback? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    final validationError = await Validators.validateMedicalFile(filePath);
    if (validationError != null) {
      if (!FileUtils.isSupportedExtension(filePath)) {
        throw UnsupportedFileException(message: validationError);
      }
      throw BadRequestException(message: validationError);
    }

    final fileName = FileUtils.extractFileName(filePath);
    final mimeType = FileUtils.resolveMimeType(filePath);
    final fileSizeBytes = await FileUtils.safeFileSize(filePath);
    final fileHash = await FileUtils.computeSha256(filePath);
    final extracted = await _documentExtractionService.extract(filePath);
    final targetLanguage = outputLanguage ?? getSelectedReportLanguage();

    if (_localReportService != null) {
      final preScanMatch = await _localReportService.findDuplicateReport(
        fileHash: fileHash,
        regionImageHash: extracted.regionImageHash,
        extractedText: extracted.compactRawText,
        contentFingerprint: extracted.signature.contentHash,
        outputLanguage: targetLanguage,
      );
      if (preScanMatch != null) {
        return AnalyzeDocumentOutcome(report: preScanMatch, isDuplicate: true);
      }
    }

    try {
      final analysis = await _aiService.analyzeDocument(
        filePath: filePath,
        mimeType: mimeType,
        outputLanguage: targetLanguage,
        apiKey: _resolveApiKey(),
        onSendProgress: onUploadProgress,
        cancelToken: cancelToken,
      );

      if (_localReportService != null) {
        final contentMatch = await _localReportService.findContentDuplicateReport(
          analysis: analysis,
          outputLanguage: targetLanguage,
        );
        if (contentMatch != null) {
          return AnalyzeDocumentOutcome(
            report: contentMatch,
            isDuplicate: true,
          );
        }
      }

      final report = MedicalReportModel(
        id: _uuid.v4(),
        fileName: fileName,
        mimeType: mimeType,
        fileSizeBytes: fileSizeBytes,
        localFilePath: filePath,
        createdAt: DateTime.now(),
        analysis: analysis,
      );

      if (_localReportService != null) {
        await _localReportService.saveReport(
          report,
          outputLanguage: targetLanguage,
          fileHash: fileHash,
          imageHash: extracted.regionImageHash,
          regionImageHash: extracted.regionImageHash,
          extractedText: extracted.compactRawText,
          contentFingerprint: extracted.signature.contentHash,
        );
      } else {
        _fallbackReports.insert(0, report);
      }

      await _recordDailyScan(UploadScanMode.report);
      reportsVersion.value++;
      return AnalyzeDocumentOutcome(report: report, isDuplicate: false);
    } on ApiException {
      rethrow;
    } catch (e) {
      AppLogger.error(
        'Failed to process or store analyzed document',
        tag: 'Repository',
        error: e,
      );
      throw const ApiException(
        message: 'Failed to process the medical document with Gemini AI.',
        code: 'REPOSITORY_ANALYSIS_ERROR',
      );
    }
  }

  /// Validates and sends a medical image or PDF to Gemini, saving the result.
  Future<MedicalReportModel> analyzeDocument({
    required String filePath,
    ReportLanguage? outputLanguage,
    ProgressCallback? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    final outcome = await analyzeDocumentWithDuplicateCheck(
      filePath: filePath,
      outputLanguage: outputLanguage,
      onUploadProgress: onUploadProgress,
      cancelToken: cancelToken,
    );
    return outcome.report;
  }

  /// Checks whether the exact same set of medicine side photos (in any order)
  /// was already analyzed in the active language.
  Future<MedicalReportModel?> findExistingMedicineScan({
    required List<String> filePaths,
    ReportLanguage? outputLanguage,
  }) async {
    final validationError = await Validators.validateMedicineSideImages(
      filePaths,
    );
    if (validationError != null || _localReportService == null) {
      return null;
    }

    final combinedHash = await FileUtils.computeMultiFileSha256(filePaths);
    final targetLanguage = outputLanguage ?? getSelectedReportLanguage();

    return _localReportService.findDuplicateReport(
      fileHash: combinedHash,
      outputLanguage: targetLanguage,
    );
  }

  /// Validates and analyzes multi-side medicine packaging photos together using
  /// Gemini AI, saves the result locally, and detects identical package scans.
  Future<AnalyzeDocumentOutcome> analyzeMedicinePackageWithDuplicateCheck({
    required List<String> filePaths,
    ReportLanguage? outputLanguage,
    ProgressCallback? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    final cleanedPaths = filePaths
        .map((path) => path.trim())
        .where((path) => path.isNotEmpty)
        .toList(growable: false);

    final validationError = await Validators.validateMedicineSideImages(
      cleanedPaths,
    );
    if (validationError != null) {
      throw BadRequestException(message: validationError);
    }

    final targetLanguage = outputLanguage ?? getSelectedReportLanguage();
    final combinedHash = await FileUtils.computeMultiFileSha256(cleanedPaths);

    if (_localReportService != null) {
      final preScanMatch = await _localReportService.findDuplicateReport(
        fileHash: combinedHash,
        outputLanguage: targetLanguage,
      );
      if (preScanMatch != null) {
        return AnalyzeDocumentOutcome(report: preScanMatch, isDuplicate: true);
      }
    }

    final imageInputs = <({String filePath, String mimeType})>[];
    var totalBytes = 0;
    for (final path in cleanedPaths) {
      imageInputs.add((
        filePath: path,
        mimeType: FileUtils.resolveMimeType(path),
      ));
      totalBytes += await FileUtils.safeFileSize(path);
    }

    final primaryPath = cleanedPaths.first;
    final extracted = await _documentExtractionService.extract(primaryPath);

    try {
      final analysis = await _aiService.analyzeMedicineImages(
        images: imageInputs,
        outputLanguage: targetLanguage,
        apiKey: _resolveApiKey(),
        onSendProgress: onUploadProgress,
        cancelToken: cancelToken,
      );

      final report = MedicalReportModel(
        id: _uuid.v4(),
        fileName: 'Medicine Pack (${cleanedPaths.length} sides)',
        mimeType: FileUtils.resolveMimeType(primaryPath),
        fileSizeBytes: totalBytes,
        localFilePath: primaryPath,
        createdAt: DateTime.now(),
        analysis: analysis,
      );

      if (_localReportService != null) {
        await _localReportService.saveReport(
          report,
          outputLanguage: targetLanguage,
          fileHash: combinedHash,
          imageHash: extracted.regionImageHash,
          regionImageHash: extracted.regionImageHash,
          extractedText: extracted.compactRawText,
          contentFingerprint: extracted.signature.contentHash,
        );
      } else {
        _fallbackReports.insert(0, report);
      }

      await _recordDailyScan(UploadScanMode.medicine);
      reportsVersion.value++;
      return AnalyzeDocumentOutcome(report: report, isDuplicate: false);
    } on ApiException {
      rethrow;
    } catch (e) {
      AppLogger.error(
        'Failed to process or store analyzed medicine package',
        tag: 'Repository',
        error: e,
      );
      throw const ApiException(
        message: 'Failed to analyze the medicine photos with Gemini AI.',
        code: 'REPOSITORY_MEDICINE_ANALYSIS_ERROR',
      );
    }
  }

  /// Returns all persisted reports sorted newest-first.
  Future<List<MedicalReportModel>> getReportHistory() async {
    if (_localReportService != null) {
      return _localReportService.getAllReports();
    }
    return List<MedicalReportModel>.unmodifiable(_fallbackReports);
  }

  Future<MedicalReportModel?> getReportById(String reportId) async {
    if (_localReportService != null) {
      return _localReportService.getReportById(reportId);
    }
    for (final report in _fallbackReports) {
      if (report.id == reportId) {
        return report;
      }
    }
    return null;
  }

  Future<void> deleteReport(String reportId) async {
    if (_localReportService != null) {
      await _localReportService.deleteReport(reportId);
    } else {
      _fallbackReports.removeWhere((item) => item.id == reportId);
    }
    reportsVersion.value++;
  }
}
