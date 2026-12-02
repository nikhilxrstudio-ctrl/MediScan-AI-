import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../common/enums/app_status.dart';
import '../../../common/enums/report_language.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../data/models/medical_report_model.dart';
import '../../../data/repositories/medical_report_repository.dart';

/// Manages report output language preference, scroll-aware title collapsing,
/// and analyzed report history access.
class SettingsController extends GetxController with ScrollCollapseMixin {
  SettingsController({required MedicalReportRepository repository})
    : _repository = repository;

  final MedicalReportRepository _repository;

  final Rx<ReportLanguage> selectedLanguage = ReportLanguage.english.obs;
  final Rx<AppStatus> reportsStatus = AppStatus.initial.obs;
  final RxList<MedicalReportModel> reports = <MedicalReportModel>[].obs;

  Worker? _reportsWorker;

  @override
  void onInit() {
    super.onInit();
    initScrollCollapse();
    selectedLanguage.value = _repository.getSelectedReportLanguage();
    loadReports();
    _reportsWorker = ever<int>(_repository.reportsVersion, (_) => loadReports());
  }

  @override
  void onClose() {
    disposeScrollCollapse();
    _reportsWorker?.dispose();
    super.onClose();
  }

  Future<void> selectLanguage(ReportLanguage language) async {
    selectedLanguage.value = language;
    await _repository.setSelectedReportLanguage(language);
  }

  Future<void> loadReports() async {
    reportsStatus.value = AppStatus.loading;
    final items = await _repository.getReportHistory();
    reports.assignAll(items);
    reportsStatus.value = items.isEmpty ? AppStatus.empty : AppStatus.success;
  }

  Future<void> deleteReport(String reportId) async {
    await _repository.deleteReport(reportId);
  }

  void openReport(MedicalReportModel report) {
    Get.toNamed<void>(AppRoutes.analysis, arguments: report);
  }

  Future<void> goToHistory() async {
    await Get.toNamed<void>(AppRoutes.history);
    await loadReports();
  }
}
