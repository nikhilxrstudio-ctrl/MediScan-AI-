import '../../core/constants/app_constants.dart';

/// Tracks daily scan usage for reports and medicine packages alongside
/// the active subscription tier's daily allowance and next reset timestamp.
class DailyUsageQuota {
  const DailyUsageQuota({
    required this.reportUsed,
    required this.medicineUsed,
    required this.nextResetAt,
    this.reportLimit = AppConstants.dailyReportScanLimit,
    this.medicineLimit = AppConstants.dailyMedicineScanLimit,
    this.isUnlimited = false,
  });

  factory DailyUsageQuota.initial([DateTime? now]) {
    final anchor = (now ?? DateTime.now()).toLocal();
    return DailyUsageQuota(
      reportUsed: 0,
      medicineUsed: 0,
      nextResetAt: DateTime(anchor.year, anchor.month, anchor.day + 1),
    );
  }

  /// Resolves today's daily scan quota for a given `<tier>_<cycle>` [activePlanId].
  factory DailyUsageQuota.forPlan({
    required int reportUsed,
    required int medicineUsed,
    required DateTime nextResetAt,
    String? activePlanId,
  }) {
    final normalized = (activePlanId ?? '').trim().toLowerCase();
    if (normalized.startsWith('premium_')) {
      return DailyUsageQuota(
        reportUsed: reportUsed,
        medicineUsed: medicineUsed,
        nextResetAt: nextResetAt,
        reportLimit: AppConstants.premiumUnlimitedQuotaValue,
        medicineLimit: AppConstants.premiumUnlimitedQuotaValue,
        isUnlimited: true,
      );
    }
    if (normalized.startsWith('plus_')) {
      return DailyUsageQuota(
        reportUsed: reportUsed,
        medicineUsed: medicineUsed,
        nextResetAt: nextResetAt,
        reportLimit: AppConstants.plusDailyReportScanLimit,
        medicineLimit: AppConstants.plusDailyMedicineScanLimit,
      );
    }
    return DailyUsageQuota(
      reportUsed: reportUsed,
      medicineUsed: medicineUsed,
      nextResetAt: nextResetAt,
    );
  }

  final int reportUsed;
  final int medicineUsed;
  final int reportLimit;
  final int medicineLimit;
  final bool isUnlimited;
  final DateTime nextResetAt;

  int get reportRemaining => isUnlimited
      ? AppConstants.premiumUnlimitedQuotaValue
      : (reportLimit - reportUsed).clamp(0, reportLimit);

  int get medicineRemaining => isUnlimited
      ? AppConstants.premiumUnlimitedQuotaValue
      : (medicineLimit - medicineUsed).clamp(0, medicineLimit);

  bool get hasReachedReportLimit =>
      !isUnlimited && reportUsed >= reportLimit;

  bool get hasReachedMedicineLimit =>
      !isUnlimited && medicineUsed >= medicineLimit;

  double get reportProgress => isUnlimited
      ? 1.0
      : (reportLimit <= 0 ? 1.0 : (reportUsed / reportLimit).clamp(0.0, 1.0));

  double get medicineProgress => isUnlimited
      ? 1.0
      : (medicineLimit <= 0
            ? 1.0
            : (medicineUsed / medicineLimit).clamp(0.0, 1.0));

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
