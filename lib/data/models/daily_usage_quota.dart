import '../../core/constants/app_constants.dart';

/// Tracks daily scan usage for reports and medicine packages alongside
/// the next local daily reset timestamp.
class DailyUsageQuota {
  const DailyUsageQuota({
    required this.reportUsed,
    required this.medicineUsed,
    required this.nextResetAt,
    this.reportLimit = AppConstants.dailyReportScanLimit,
    this.medicineLimit = AppConstants.dailyMedicineScanLimit,
  });

  factory DailyUsageQuota.initial([DateTime? now]) {
    final anchor = (now ?? DateTime.now()).toLocal();
    return DailyUsageQuota(
      reportUsed: 0,
      medicineUsed: 0,
      nextResetAt: DateTime(anchor.year, anchor.month, anchor.day + 1),
    );
  }

  final int reportUsed;
  final int medicineUsed;
  final int reportLimit;
  final int medicineLimit;
  final DateTime nextResetAt;

  int get reportRemaining => (reportLimit - reportUsed).clamp(0, reportLimit);

  int get medicineRemaining =>
      (medicineLimit - medicineUsed).clamp(0, medicineLimit);

  bool get hasReachedReportLimit => reportUsed >= reportLimit;

  bool get hasReachedMedicineLimit => medicineUsed >= medicineLimit;

  double get reportProgress =>
      reportLimit <= 0 ? 1.0 : (reportUsed / reportLimit).clamp(0.0, 1.0);

  double get medicineProgress => medicineLimit <= 0
      ? 1.0
      : (medicineUsed / medicineLimit).clamp(0.0, 1.0);

  String formatTimeUntilReset([DateTime? referenceNow]) {
    final now = (referenceNow ?? DateTime.now()).toLocal();
    final diff = nextResetAt.difference(now);
    if (diff.isNegative || diff.inMinutes < 1) {
      return 'soon';
    }
    final hours = diff.inHours;
    final minutes = diff.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}
