import 'package:get/get.dart';

import '../../../common/enums/app_status.dart';
import '../../../common/enums/document_type.dart';
import '../../../core/services/device_action_service.dart';
import '../../../core/utils/checkup_date_utils.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../data/models/ai_analysis_model.dart';
import '../../../data/models/medical_report_model.dart';
import '../../../data/models/medicine_model.dart';
import '../../../data/models/patient_information_model.dart';
import '../../../data/models/test_result_model.dart';

/// Manages display state and follow-up actions for a single analyzed medical report.
class AnalysisController extends GetxController with ScrollCollapseMixin {
  AnalysisController({DeviceActionService? deviceActionService})
    : _deviceActionService = deviceActionService;

  final DeviceActionService? _deviceActionService;

  final Rx<AppStatus> status = AppStatus.initial.obs;
  final Rxn<MedicalReportModel> report = Rxn<MedicalReportModel>();
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    initScrollCollapse();
    _loadReportFromArguments();
  }

  @override
  void onClose() {
    disposeScrollCollapse();
    super.onClose();
  }

  void _loadReportFromArguments() {
    final arguments = Get.arguments;
    if (arguments is MedicalReportModel) {
      if (arguments.analysis.isEmptyAnalysis) {
        status.value = AppStatus.empty;
        return;
      }
      report.value = arguments;
      status.value = AppStatus.success;
      return;
    }

    if (arguments is String && arguments.trim().isNotEmpty) {
      errorMessage.value = arguments;
      status.value = AppStatus.error;
      return;
    }

    status.value = AppStatus.empty;
  }

  AiAnalysisModel? get analysis => report.value?.analysis;

  bool get isMedicineScan =>
      report.value?.documentType == DocumentType.medicineScan;

  PatientInformationModel? get patientInformation =>
      analysis?.patientInformation;

  List<MedicineModel> get medicines =>
      analysis?.medicines ?? const <MedicineModel>[];

  List<TestResultModel> get testResults =>
      analysis?.testResults ?? const <TestResultModel>[];

  List<String> get medicalFindings =>
      analysis?.medicalFindings ?? const <String>[];

  List<String> get precautions =>
      analysis?.precautions ?? const <String>[];

  List<String> get unclearInformation =>
      analysis?.unclearInformation ?? const <String>[];

  List<String> get consultationQuestions =>
      analysis?.doctorConsultationQuestions ?? const <String>[];

  String? get rawNextCheckupDate {
    final raw = patientInformation?.nextCheckupDate?.trim();
    if (raw == null || raw.isEmpty) return null;
    return raw;
  }

  DateTime? get parsedNextCheckupDate => CheckupDateUtils.parseCheckupDate(
    rawNextCheckupDate,
    referenceDate: report.value?.createdAt,
  );

  String get formattedNextCheckupDate => CheckupDateUtils.formatCheckupDate(
    rawNextCheckupDate,
    referenceDate: report.value?.createdAt,
  );

  String? get contactNumber {
    final raw = patientInformation?.contactNumber?.trim();
    if (raw == null || raw.isEmpty) return null;
    return raw;
  }

  String get dialableContactNumber =>
      CheckupDateUtils.sanitizePhoneNumber(contactNumber);

  bool get hasNextCheckupReminder => parsedNextCheckupDate != null;

  bool get hasContactCallAction => dialableContactNumber.isNotEmpty;

  bool get hasBottomActions => hasNextCheckupReminder || hasContactCallAction;

  DeviceActionService _resolveDeviceActionService() {
    final injected = _deviceActionService;
    if (injected != null) return injected;
    if (Get.isRegistered<DeviceActionService>()) {
      return Get.find<DeviceActionService>();
    }
    return DeviceActionService();
  }

  /// Opens the phone's available calendar app pre-filled with the checkup date.
  Future<bool> openCheckupReminder() async {
    final date = parsedNextCheckupDate;
    if (date == null) return false;

    final doctor = patientInformation?.doctorName?.trim();
    final facility = patientInformation?.facility?.trim();
    final title = (doctor != null && doctor.isNotEmpty)
        ? 'Follow-up with $doctor'
        : (facility != null && facility.isNotEmpty)
        ? 'Checkup at $facility'
        : 'Medical Follow-up Checkup';

    final notes = <String>[
      if (doctor != null && doctor.isNotEmpty) 'Doctor: $doctor',
      if (facility != null && facility.isNotEmpty) 'Clinic/Hospital: $facility',
      if (contactNumber != null) 'Contact: $contactNumber',
      if ((report.value?.summary.trim() ?? '').isNotEmpty)
        'Summary: ${report.value!.summary.trim()}',
    ].join('\n');

    return _resolveDeviceActionService().openCalendarReminder(
      checkupDate: date,
      title: title,
      description: notes,
      location: facility ?? '',
    );
  }

  /// Launches the device dialer with the extracted clinic/doctor number.
  Future<bool> callContactNumber() async {
    final dialable = dialableContactNumber;
    if (dialable.isEmpty) return false;
    return _resolveDeviceActionService().dialPhoneNumber(dialable);
  }
}
