import 'package:get/get.dart';

import '../../../common/enums/app_status.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../data/models/ai_analysis_model.dart';
import '../../../data/models/medical_report_model.dart';
import '../../../data/models/medicine_model.dart';
import '../../../data/models/patient_information_model.dart';
import '../../../data/models/test_result_model.dart';

/// Manages display state for a single analyzed medical report.
class AnalysisController extends GetxController with ScrollCollapseMixin {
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
}
