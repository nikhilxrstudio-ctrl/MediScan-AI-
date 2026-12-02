import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reusable [AnnotatedRegion] wrapper that blends the device status bar and
/// bottom system navigation bar seamlessly with the underlying app surfaces.
class CommonAnnotatedRegion extends StatelessWidget {
  const CommonAnnotatedRegion({
    super.key,
    required this.child,
    this.statusBarColor = Colors.transparent,
    this.navigationBarColor = Colors.transparent,
    this.dividerColor = Colors.transparent,
  });

  final Widget child;
  final Color statusBarColor;
  final Color navigationBarColor;
  final Color dividerColor;

  /// Default light-theme system bar overlay style shared with [AppTheme].
  static SystemUiOverlayStyle overlayStyle({
    Color statusBarColor = Colors.transparent,
    Color navigationBarColor = Colors.transparent,
    Color dividerColor = Colors.transparent,
  }) {
    return SystemUiOverlayStyle(
      statusBarColor: statusBarColor,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: navigationBarColor,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: dividerColor,
      systemNavigationBarContrastEnforced: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle(
        statusBarColor: statusBarColor,
        navigationBarColor: navigationBarColor,
        dividerColor: dividerColor,
      ),
      child: child,
    );
  }
}
