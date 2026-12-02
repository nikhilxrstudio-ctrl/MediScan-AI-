import 'package:flutter/foundation.dart';

/// Development-only logger that avoids emitting sensitive medical data or secrets.
abstract final class AppLogger {
  static void debug(String message, {String tag = 'MediScan'}) {
    if (!kDebugMode) return;
    debugPrint('[$tag] [DEBUG] $message');
  }

  static void info(String message, {String tag = 'MediScan'}) {
    if (!kDebugMode) return;
    debugPrint('[$tag] [INFO] $message');
  }

  static void warning(String message, {String tag = 'MediScan'}) {
    if (!kDebugMode) return;
    debugPrint('[$tag] [WARN] $message');
  }

  static void error(
    String message, {
    String tag = 'MediScan',
    Object? error,
  }) {
    if (!kDebugMode) return;
    final suffix = error != null ? ' | errorType=${error.runtimeType}' : '';
    debugPrint('[$tag] [ERROR] $message$suffix');
  }
}
