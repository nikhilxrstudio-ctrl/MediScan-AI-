import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../common/enums/app_status.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../data/models/medical_report_model.dart';
import '../../../data/repositories/medical_report_repository.dart';

/// Manages the list of previously analyzed reports from the repository.
class HistoryController extends GetxController with ScrollCollapseMixin {
  HistoryController({required MedicalReportRepository repository})
    : _repository = repository;

  final MedicalReportRepository _repository;

  final Rx<AppStatus> status = AppStatus.initial.obs;
  final RxList<MedicalReportModel> reports = <MedicalReportModel>[].obs;
  final RxString errorMessage = ''.obs;

  Worker? _reportsWorker;

  @override
  void onInit() {
    super.onInit();
    initScrollCollapse();
    loadReports();
    _reportsWorker = ever<int>(_repository.reportsVersion, (_) => loadReports());
  }

  @override
  void onClose() {
    disposeScrollCollapse();
    _reportsWorker?.dispose();
    super.onClose();
  }

  Future<void> loadReports() async {
    status.value = AppStatus.loading;
    errorMessage.value = '';

    try {
      final result = await _repository.getReportHistory();
      reports.assignAll(result);
      status.value = reports.isEmpty ? AppStatus.empty : AppStatus.success;
      if (reports.isEmpty) {
        showCollapsedTitle.value = false;
      }
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      status.value = AppStatus.error;
    } catch (_) {
      errorMessage.value = 'Unable to load report history.';
      status.value = AppStatus.error;
    }
  }

  Future<void> deleteReport(String reportId) async {
    try {
      await _repository.deleteReport(reportId);
      reports.removeWhere((item) => item.id == reportId);
      if (reports.isEmpty) {
        status.value = AppStatus.empty;
        showCollapsedTitle.value = false;
      }
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    }
  }

  void openReport(MedicalReportModel report) {
    Get.toNamed<void>(AppRoutes.analysis, arguments: report);
  }

  Future<void> goToUpload() async {
    await Get.toNamed<void>(AppRoutes.upload);
    await loadReports();
  }
}
