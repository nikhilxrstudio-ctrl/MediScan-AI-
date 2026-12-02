import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_svg_icon.dart';
import '../../../../common/widgets/common_text.dart';

class OnboardingHighlightItem {
  const OnboardingHighlightItem({
    required this.iconPath,
    required this.title,
    required this.subtitle,
    this.iconColor = AppColors.primary,
    this.badgeColor = AppColors.primaryTint,
  });

  final String iconPath;
  final String title;
  final String subtitle;
  final Color iconColor;
  final Color badgeColor;
}

class OnboardingInfoStep extends StatefulWidget {
  const OnboardingInfoStep({
    super.key,
    required this.heroIconPath,
    required this.title,
    required this.subtitle,
    required this.highlights,
    this.heroColor = AppColors.primary,
    this.heroBgColor = AppColors.primaryTint,
    this.isActive = true,
  });

  final String heroIconPath;
  final String title;
  final String subtitle;
  final List<OnboardingHighlightItem> highlights;
  final Color heroColor;
  final Color heroBgColor;
  final bool isActive;

  @override
  State<OnboardingInfoStep> createState() => _OnboardingInfoStepState();
}

class _OnboardingInfoStepState extends State<OnboardingInfoStep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _timelineController;

  @override
  void initState() {
    super.initState();
    _timelineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.isActive) {
      _timelineController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant OnboardingInfoStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _timelineController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _timelineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connectorCount = (widget.highlights.length - 1).clamp(1, 10);

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: AppDimensions.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SizedBox(height: 10.h),
              Container(
                width: 72.w,
                height: 72.w,
                decoration: BoxDecoration(
                  color: widget.heroBgColor,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                  border: Border.all(
                    color: widget.heroColor.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: CommonSvgIcon(
                    widget.heroIconPath,
                    size: 34.sp,
                    color: widget.heroColor,
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              CommonText(
                widget.title,
                fontSize: 21.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                isStylish: true,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 6.h),
              CommonText(
                widget.subtitle,
                fontSize: 12.5.sp,
                color: AppColors.textSecondary,
                textAlign: TextAlign.center,
                height: 1.45,
              ),
              SizedBox(height: 22.h),
              CommonCard(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDimensions.lg,
                  vertical: 20.h,
                ),
                child: AnimatedBuilder(
                  animation: _timelineController,
                  builder: (context, _) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: List<Widget>.generate(
                        widget.highlights.length,
                        (index) {
                          final item = widget.highlights[index];
                          final isLast = index == widget.highlights.length - 1;
                          final segmentStart = index / connectorCount;
                          final segmentEnd = (index + 1) / connectorCount;
                          final segmentProgress = isLast
                              ? 0.0
                              : Interval(
                                  segmentStart.clamp(0.0, 1.0),
                                  segmentEnd.clamp(0.0, 1.0),
                                  curve: Curves.easeOutCubic,
                                ).transform(_timelineController.value);

                          return _VerticalTimelineItem(
                            item: item,
                            showConnector: !isLast,
                            fillProgress: segmentProgress,
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 12.h),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerticalTimelineItem extends StatelessWidget {
  const _VerticalTimelineItem({
    required this.item,
    required this.showConnector,
    required this.fillProgress,
  });

  final OnboardingHighlightItem item;
  final bool showConnector;
  final double fillProgress;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 40.w,
            child: Column(
              children: <Widget>[
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: item.badgeColor,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                  child: Center(
                    child: CommonSvgIcon(
                      item.iconPath,
                      size: 19.sp,
                      color: item.iconColor,
                    ),
                  ),
                ),
                if (showConnector)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 6.h),
                        child: CustomPaint(
                          size: Size(2.5.w, double.infinity),
                          painter: _DashedLinePainter(
                            trackColor: AppColors.primary.withValues(alpha: 0.16),
                            fillColor: AppColors.primary,
                            fillProgress: fillProgress,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: 1.h,
                bottom: showConnector ? 34.h : 0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  CommonText(
                    item.title,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  SizedBox(height: 3.h),
                  CommonText(
                    item.subtitle,
                    fontSize: 11.5.sp,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({
    required this.trackColor,
    required this.fillColor,
    required this.fillProgress,
  });

  final Color trackColor;
  final Color fillColor;
  final double fillProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    const dashHeight = 4.5;
    const dashSpace = 4.5;
    final centerX = size.width / 2;
    final filledLimitY = size.height * fillProgress.clamp(0.0, 1.0);

    var startY = 0.0;
    while (startY < size.height) {
      final endY = (startY + dashHeight).clamp(0.0, size.height);
      canvas.drawLine(
        Offset(centerX, startY),
        Offset(centerX, endY),
        trackPaint,
      );

      if (filledLimitY > startY) {
        final activeEndY = endY < filledLimitY ? endY : filledLimitY;
        canvas.drawLine(
          Offset(centerX, startY),
          Offset(centerX, activeEndY),
          fillPaint,
        );
      }

      startY += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.fillProgress != fillProgress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.fillColor != fillColor;
}
