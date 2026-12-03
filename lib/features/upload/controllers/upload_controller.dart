import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../app/routes/app_routes.dart';
import '../../../common/enums/app_status.dart';
import '../../../common/enums/upload_scan_mode.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/file_utils.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/medical_report_model.dart';
import '../../../data/repositories/medical_report_repository.dart';

/// Manages document/image selection, validation, and AI analysis submission.
class UploadController extends GetxController with ScrollCollapseMixin {
  UploadController({
    required MedicalReportRepository repository,
    required NotificationService notificationService,
    ImagePicker? imagePicker,
  }) : _repository = repository,
       _notificationService = notificationService,
       _imagePicker = imagePicker ?? ImagePicker();

  final MedicalReportRepository _repository;
  final NotificationService _notificationService;
  final ImagePicker _imagePicker;

  final Rx<AppStatus> status = AppStatus.initial.obs;
  final Rx<UploadScanMode> scanMode = UploadScanMode.report.obs;
  final RxList<String?> medicineSidePaths = <String?>[null, null].obs;
  final RxnString selectedFilePath = RxnString();
  final RxnString selectedFileName = RxnString();
  final RxnString selectedFileSize = RxnString();
  final RxBool isSelectedImage = false.obs;
  final RxnString errorMessage = RxnString();
  final RxDouble uploadProgress = 0.0.obs;
  final Rxn<MedicalReportModel> duplicateReport = Rxn<MedicalReportModel>();

  String get selectedLanguageLabel =>
      _repository.getSelectedReportLanguage().displayLabel;

  @override
  void onInit() {
    super.onInit();
    initScrollCollapse();
    _applyInitialScanModeFromArguments();
  }

  void _applyInitialScanModeFromArguments() {
    final args = Get.arguments;
    if (args is UploadScanMode) {
      scanMode.value = args;
    } else if (args is Map && args['scanMode'] is UploadScanMode) {
      scanMode.value = args['scanMode'] as UploadScanMode;
    }
  }

  @override
  void onClose() {
    disposeScrollCollapse();
    super.onClose();
  }

  bool get isMedicineMode => scanMode.value == UploadScanMode.medicine;

  bool get hasSelectedFile =>
      selectedFilePath.value != null && selectedFilePath.value!.isNotEmpty;

  List<String> get selectedMedicinePaths => medicineSidePaths
      .whereType<String>()
      .where((path) => path.trim().isNotEmpty)
      .toList(growable: false);

  int get uploadedMedicineSideCount => selectedMedicinePaths.length;

  bool get hasMinimumMedicineSides =>
      uploadedMedicineSideCount >= AppConstants.minMedicineSideImages;

  bool get canAddMoreMedicineSides =>
      medicineSidePaths.length < AppConstants.maxMedicineSideImages;

  bool get canSubmitAnalysis =>
      isMedicineMode ? hasMinimumMedicineSides : hasSelectedFile;

  void switchScanMode(UploadScanMode mode) {
    if (status.value.isLoading || scanMode.value == mode) {
      return;
    }
    scanMode.value = mode;
    errorMessage.value = null;
    if (status.value.isError) {
      status.value = AppStatus.initial;
    }
  }

  Future<void> pickFromGallery() async {
    await _pickImage(ImageSource.gallery);
  }

  Future<void> captureFromCamera() async {
    final granted = await _ensureCameraPermission(
      'Camera permission is required to capture a medical document.',
    );
    if (!granted) return;

    await _pickImage(ImageSource.camera);
  }

  Future<void> pickMedicineSideFromGallery(int index) async {
    await _pickMedicineSide(index: index, source: ImageSource.gallery);
  }

  Future<void> captureMedicineSideFromCamera(int index) async {
    final granted = await _ensureCameraPermission(
      'Camera permission is required to capture medicine photos.',
    );
    if (!granted) return;

    await _pickMedicineSide(index: index, source: ImageSource.camera);
  }

  Future<void> pickMultipleMedicineSidesFromGallery() async {
    errorMessage.value = null;
    try {
      final picked = await _imagePicker.pickMultiImage(
        limit: AppConstants.maxMedicineSideImages,
      );
      if (picked.isEmpty) return;

      for (final file in picked) {
        final validationError = await _validateSingleMedicineImage(file.path);
        if (validationError != null) {
          errorMessage.value = validationError;
          return;
        }
        _insertMedicineSidePath(file.path);
      }

      if (status.value.isError) {
        status.value = AppStatus.initial;
      }
    } catch (_) {
      errorMessage.value = 'Unable to pick multiple images. Please try again.';
    }
  }

  void addMedicineSideSlot() {
    if (!canAddMoreMedicineSides) return;
    medicineSidePaths.add(null);
  }

  void removeMedicineSide(int index) {
    if (index < 0 || index >= medicineSidePaths.length) return;
    if (index < AppConstants.minMedicineSideImages) {
      medicineSidePaths[index] = null;
    } else {
      medicineSidePaths.removeAt(index);
    }
    errorMessage.value = null;
    if (status.value.isError) {
      status.value = AppStatus.initial;
    }
  }

  Future<void> pickPdfDocument() async {
    errorMessage.value = null;
    try {
      final pickedFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: AppConstants.supportedDocumentExtensions,
      );
      if (pickedFile == null || pickedFile.path == null) return;

      await _applySelectedFile(pickedFile.path!);
    } catch (_) {
      errorMessage.value = 'Unable to open file picker. Please try again.';
    }
  }

  void clearSelectedFile() {
    selectedFilePath.value = null;
    selectedFileName.value = null;
    selectedFileSize.value = null;
    isSelectedImage.value = false;
    errorMessage.value = null;
    uploadProgress.value = 0.0;
    if (status.value.isError) {
      status.value = AppStatus.initial;
    }
  }

  bool get hasUserGeminiApiKey => _repository.hasUserGeminiApiKey();

  String get maskedGeminiApiKey => _repository.getMaskedUserGeminiApiKey();

  Future<void> saveGeminiApiKey(String apiKey) =>
      _repository.saveUserGeminiApiKey(apiKey);

  Future<void> clearGeminiApiKey() => _repository.clearUserGeminiApiKey();

  Future<void> analyzeReport({
    ValueChanged<MedicalReportModel>? onDuplicateFound,
    Future<bool> Function({String? reason})? onApiKeyRequired,
  }) async {
    if (status.value.isLoading) {
      return;
    }

    final medicineMode = isMedicineMode;
    final sidePaths = selectedMedicinePaths;
    final filePath = selectedFilePath.value;

    final validationError = medicineMode
        ? await Validators.validateMedicineSideImages(sidePaths)
        : await Validators.validateMedicalFile(filePath);
    if (validationError != null) {
      errorMessage.value = validationError;
      status.value = AppStatus.error;
      return;
    }

    errorMessage.value = null;
    duplicateReport.value = null;
    status.value = AppStatus.loading;
    uploadProgress.value = 0.0;

    try {
      final existingReport = medicineMode
          ? await _repository.findExistingMedicineScan(filePaths: sidePaths)
          : await _repository.findExistingReportForFile(filePath: filePath!);
      if (existingReport != null) {
        status.value = AppStatus.initial;
        duplicateReport.value = existingReport;
        onDuplicateFound?.call(existingReport);
        return;
      }

      if (onApiKeyRequired != null &&
          !_repository.hasConfiguredGeminiApiKey()) {
        status.value = AppStatus.initial;
        final configured = await onApiKeyRequired();
        if (!configured) {
          return;
        }
        status.value = AppStatus.loading;
      }

      await _notificationService.ensurePermission();

      final outcome = medicineMode
          ? await _repository.analyzeMedicinePackageWithDuplicateCheck(
              filePaths: sidePaths,
              onUploadProgress: (sent, total) {
                if (total > 0) {
                  uploadProgress.value = sent / total;
                }
              },
            )
          : await _repository.analyzeDocumentWithDuplicateCheck(
              filePath: filePath!,
              onUploadProgress: (sent, total) {
                if (total > 0) {
                  uploadProgress.value = sent / total;
                }
              },
            );

      if (outcome.isDuplicate) {
        status.value = AppStatus.initial;
        duplicateReport.value = outcome.report;
        onDuplicateFound?.call(outcome.report);
        return;
      }

      final report = outcome.report;
      status.value = AppStatus.success;
      await _notificationService.showAnalysisCompletedNotification(
        reportTitle: report.displayTitle,
        reportId: report.id,
      );

      Get.toNamed<void>(AppRoutes.analysis, arguments: report);
    } on ApiException catch (e) {
      if (onApiKeyRequired != null &&
          (e is ConfigurationException || e is UnauthorizedException)) {
        status.value = AppStatus.initial;
        final updated = await onApiKeyRequired(reason: e.message);
        if (updated) {
          await analyzeReport(
            onDuplicateFound: onDuplicateFound,
            onApiKeyRequired: onApiKeyRequired,
          );
          return;
        }
      }
      errorMessage.value = e.message;
      status.value = AppStatus.error;
      await _notificationService.showAnalysisFailedNotification(
        reason: e.message,
      );
    } catch (_) {
      const fallbackMessage =
          'An unexpected error occurred while analyzing your document.';
      errorMessage.value = fallbackMessage;
      status.value = AppStatus.error;
      await _notificationService.showAnalysisFailedNotification(
        reason: fallbackMessage,
      );
    }
  }

  void openExistingReport(MedicalReportModel report) {
    duplicateReport.value = null;
    Get.toNamed<void>(AppRoutes.analysis, arguments: report);
  }

  Future<bool> _ensureCameraPermission(String deniedMessage) async {
    final permissionStatus = await Permission.camera.request();
    if (permissionStatus.isGranted) {
      return true;
    }
    errorMessage.value = permissionStatus.isPermanentlyDenied
        ? 'Camera permission is permanently denied. Enable it in device settings.'
        : deniedMessage;
    return false;
  }

  Future<void> _pickMedicineSide({
    required int index,
    required ImageSource source,
  }) async {
    if (index < 0 || index >= medicineSidePaths.length) return;
    errorMessage.value = null;
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: source == ImageSource.camera ? 90 : null,
      );
      if (picked == null) return;

      final validationError = await _validateSingleMedicineImage(picked.path);
      if (validationError != null) {
        errorMessage.value = validationError;
        return;
      }

      medicineSidePaths[index] = picked.path;
      errorMessage.value = null;
      if (status.value.isError) {
        status.value = AppStatus.initial;
      }
    } catch (_) {
      errorMessage.value = 'Unable to select image. Please try again.';
    }
  }

  Future<String?> _validateSingleMedicineImage(String path) async {
    final validationError = await Validators.validateMedicalFile(path);
    if (validationError != null) {
      return validationError;
    }
    if (!FileUtils.isImageFile(path)) {
      return 'Medicine photos must be an image file (JPG, PNG, WEBP, HEIC).';
    }
    return null;
  }

  void _insertMedicineSidePath(String path) {
    final emptyIndex = medicineSidePaths.indexWhere(
      (existing) => existing == null || existing.trim().isEmpty,
    );
    if (emptyIndex != -1) {
      medicineSidePaths[emptyIndex] = path;
      return;
    }
    if (canAddMoreMedicineSides) {
      medicineSidePaths.add(path);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    errorMessage.value = null;
    try {
      // Preserve original bytes for gallery picks so SHA-256 duplicate checks
      // match reliably when the same image is selected again.
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: source == ImageSource.camera ? 90 : null,
      );
      if (picked == null) return;

      await _applySelectedFile(picked.path);
    } catch (_) {
      errorMessage.value = 'Unable to select image. Please try again.';
    }
  }

  Future<void> _applySelectedFile(String path) async {
    final validationError = await Validators.validateMedicalFile(path);
    if (validationError != null) {
      errorMessage.value = validationError;
      return;
    }

    final sizeBytes = await FileUtils.safeFileSize(path);
    selectedFilePath.value = path;
    selectedFileName.value = FileUtils.extractFileName(path);
    selectedFileSize.value = FileUtils.formatFileSize(sizeBytes);
    isSelectedImage.value = FileUtils.isImageFile(path);
    errorMessage.value = null;
    status.value = AppStatus.initial;
  }
}
