import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../common/enums/app_status.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/utils/scroll_collapse_mixin.dart';
import '../../../data/models/medical_report_model.dart';
import '../../../data/repositories/medical_report_repository.dart';

/// Coordinates Home tab navigation, scroll-aware AppBar title state,
/// and recent medical reports preview.
class HomeController extends GetxController
    with ScrollCollapseMixin, GetSingleTickerProviderStateMixin {
  HomeController({required MedicalReportRepository repository})
    : _repository = repository;

  final MedicalReportRepository _repository;

  late final TabController tabController;
  final RxInt currentTabIndex = 0.obs;
  final Rx<AppStatus> status = AppStatus.initial.obs;
  final RxList<MedicalReportModel> recentReports = <MedicalReportModel>[].obs;
  final RxString errorMessage = ''.obs;

  Worker? _reportsWorker;

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 2, vsync: this);
    tabController.addListener(_onTabChanged);
    initScrollCollapse();
    loadRecentReports();
    _reportsWorker = ever<int>(
      _repository.reportsVersion,
      (_) => loadRecentReports(),
    );
  }

  @override
  void onClose() {
    tabController.removeListener(_onTabChanged);
    tabController.dispose();
    disposeScrollCollapse();
    _reportsWorker?.dispose();
    super.onClose();
  }

  void _onTabChanged() {
    if (currentTabIndex.value != tabController.index) {
      currentTabIndex.value = tabController.index;
    }
  }

  /// Navigates back to the Home tab when the user presses Back on Settings.
  void switchToHomeTab() {
    if (tabController.index != 0) {
      tabController.animateTo(0);
    }
  }

  Future<void> loadRecentReports() async {
    status.value = AppStatus.loading;
    errorMessage.value = '';

    try {
      final reports = await _repository.getReportHistory();
      recentReports.assignAll(reports.take(5));
      status.value = recentReports.isEmpty ? AppStatus.empty : AppStatus.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      status.value = AppStatus.error;
    } catch (_) {
      errorMessage.value = 'Unable to load recent reports right now.';
      status.value = AppStatus.error;
    }
  }

  Future<void> goToUpload() async {
    await Get.toNamed<void>(AppRoutes.upload);
    await loadRecentReports();
  }

  Future<void> goToHistory() async {
    await Get.toNamed<void>(AppRoutes.history);
    await loadRecentReports();
  }

  void openReport(MedicalReportModel report) {
    Get.toNamed<void>(AppRoutes.analysis, arguments: report);
  }
}
