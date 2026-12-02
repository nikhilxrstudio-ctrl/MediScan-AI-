/// Represents the standardized lifecycle state of a screen or async operation.
enum AppStatus {
  initial,
  loading,
  success,
  empty,
  error,
}

extension AppStatusX on AppStatus {
  bool get isInitial => this == AppStatus.initial;
  bool get isLoading => this == AppStatus.loading;
  bool get isSuccess => this == AppStatus.success;
  bool get isEmpty => this == AppStatus.empty;
  bool get isError => this == AppStatus.error;
}
