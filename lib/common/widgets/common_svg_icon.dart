import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';

/// Reusable monochrome/duotone SVG icon tinted dynamically to [color].
class CommonSvgIcon extends StatelessWidget {
  const CommonSvgIcon(
    this.assetPath, {
    super.key,
    this.size = 22,
    this.color = AppColors.primary,
  });

  final String assetPath;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
