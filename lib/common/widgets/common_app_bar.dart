import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import 'common_annotated_region.dart';
import 'common_text.dart';

/// Reusable circular AppBar icon button with consistent sizing, circle color,
/// and centered icon.
class CommonAppBarIconButton extends StatelessWidget {
  const CommonAppBarIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.backgroundColor,
    this.iconColor = AppColors.primary,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final Color? backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: 38.w,
      height: 38.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor ?? AppColors.surface.withValues(alpha: 0.88),
        border: Border.all(color: AppColors.border, width: 0.8),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF6D28D9).withValues(alpha: 0.08),
            blurRadius: 10.r,
            offset: Offset(0, 3.h),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          icon,
          size: 19.sp,
          color: iconColor,
        ),
      ),
    );

    if (onTap == null) {
      return tooltip != null ? Tooltip(message: tooltip!, child: content) : content;
    }

    final clickable = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: content,
      ),
    );

    return tooltip != null
        ? Tooltip(message: tooltip!, child: clickable)
        : clickable;
  }
}

/// Standard transparent application top bar designed to sit seamlessly over
/// [CommonTopBackdrop] without divider lines.
class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CommonAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.showBackButton = true,
    this.onBackPressed,
    this.actions,
    this.leading,
    this.leadingIcon,
    this.backgroundColor = Colors.transparent,
  });

  final String? title;
  final Widget? titleWidget;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final List<Widget>? actions;
  final Widget? leading;
  final IconData? leadingIcon;
  final Color backgroundColor;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final resolvedLeading = _buildLeading();
    final resolvedTitle =
        titleWidget ??
        (title != null
            ? CommonText(
                title!,
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                maxLines: 1,
              )
            : null);

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: backgroundColor,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: CommonAnnotatedRegion.overlayStyle(),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leadingWidth: resolvedLeading != null ? 54.w : null,
      leading: resolvedLeading != null
          ? Padding(
              padding: EdgeInsets.only(left: 16.w),
              child: Center(child: resolvedLeading),
            )
          : null,
      title: resolvedTitle,
      actions: actions != null && actions!.isNotEmpty
          ? <Widget>[
              Padding(
                padding: EdgeInsets.only(right: 16.w),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: actions!,
                ),
              ),
            ]
          : null,
    );
  }

  Widget? _buildLeading() {
    if (leading != null) {
      return leading;
    }
    if (showBackButton) {
      return CommonAppBarIconButton(
        icon: CupertinoIcons.chevron_back,
        tooltip: 'Back',
        onTap: onBackPressed ?? Get.back<void>,
      );
    }
    if (leadingIcon != null) {
      return CommonAppBarIconButton(
        icon: leadingIcon!,
      );
    }
    return null;
  }
}

/// Transparent AppBar whose centered title fades in when [isCollapsed] is true.
class CommonCollapsibleAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const CommonCollapsibleAppBar({
    super.key,
    required this.title,
    required this.isCollapsed,
    this.showBackButton = false,
    this.isStylishTitle = true,
  });

  final String title;
  final bool isCollapsed;
  final bool showBackButton;
  final bool isStylishTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return CommonAppBar(
      showBackButton: showBackButton,
      backgroundColor: isCollapsed
          ? const Color(0xFFEDE5FF).withValues(alpha: 0.92)
          : Colors.transparent,
      titleWidget: AnimatedOpacity(
        opacity: isCollapsed ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: CommonText(
          title,
          fontSize: isStylishTitle ? 19.sp : 16.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          isStylish: isStylishTitle,
          maxLines: 1,
        ),
      ),
    );
  }
}

/// Centered page title & subtitle placed below the AppBar that fades out as
/// [isCollapsed] becomes true.
class CommonPageTitleHeader extends StatelessWidget {
  const CommonPageTitleHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isCollapsed,
    this.isStylishTitle = true,
    this.subtitleMaxLines,
    this.titleFontSize,
    this.subtitleFontSize,
  });

  final String title;
  final String subtitle;
  final bool isCollapsed;
  final bool isStylishTitle;
  final int? subtitleMaxLines;
  final double? titleFontSize;
  final double? subtitleFontSize;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: isCollapsed ? 0.0 : 1.0,
      duration: const Duration(milliseconds: 200),
      child: Center(
        child: Column(
          children: <Widget>[
            CommonText(
              title,
              fontSize: isStylishTitle ? 24.sp : 20.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              textAlign: TextAlign.center,
              isStylish: isStylishTitle,
            ),
            SizedBox(height: 4.h),
            CommonText(
              subtitle,
              fontSize: 12.sp,
              color: AppColors.textSecondary,
              textAlign: TextAlign.center,
              maxLines: subtitleMaxLines,
            ),
          ],
        ),
      ),
    );
  }
}
