import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/widgets/common_annotated_region.dart';
import '../../../common/widgets/common_text.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/asset_constants.dart';
import '../controllers/splash_controller.dart';

class SplashScreen extends GetView<SplashController> {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const CommonAnnotatedRegion(
      child: Scaffold(
        body: _SplashAnimatedBody(),
      ),
    );
  }
}

class _SplashAnimatedBody extends StatefulWidget {
  const _SplashAnimatedBody();

  @override
  State<_SplashAnimatedBody> createState() => _SplashAnimatedBodyState();
}

class _SplashAnimatedBodyState extends State<_SplashAnimatedBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _lightReveal;
  late final Animation<double> _lightMotion;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<Offset> _logoSlide;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );

    _lightReveal = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );
    _lightMotion = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 1.0, curve: Curves.easeInOutCubic),
    );

    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.08, 0.48, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.08, 0.56, curve: Curves.easeOutBack),
      ),
    );
    _logoSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.08, 0.52, curve: Curves.easeOutCubic),
      ),
    );

    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.24, 0.64, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.24, 0.68, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.36, 0.78, curve: Curves.easeOut),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.36, 0.80, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CommonTopBackdrop(
      height: 360.h,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? child) {
                final reveal = _lightReveal.value;
                final motion = _lightMotion.value;
                final sweepWave = math.sin(motion * math.pi);

                return Stack(
                  clipBehavior: Clip.hardEdge,
                  children: <Widget>[
                    // Top-center light wash flowing gently downward into place.
                    Positioned(
                      top: -90.h + (90.h * motion),
                      left: -30.w,
                      right: -30.w,
                      height: 320.h,
                      child: Opacity(
                        opacity: reveal,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: const Alignment(0, -0.85),
                              radius: 1.05 + (0.08 * sweepWave),
                              colors: <Color>[
                                AppColors.secondary.withValues(alpha: 0.34),
                                const Color(0xFFE7DCFF).withValues(alpha: 0.24),
                                AppColors.background.withValues(alpha: 0.0),
                              ],
                              stops: const <double>[0.0, 0.52, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Soft left-top ambient light orb gliding smoothly toward center.
                    _TopLightOrb(
                      top: -195.h + (95.h * motion),
                      left: -135.w + (95.w * motion),
                      size: 320.w,
                      opacity: reveal,
                      colors: <Color>[
                        AppColors.primary.withValues(alpha: 0.22),
                        const Color(0xFFDCD0FF).withValues(alpha: 0.14),
                        AppColors.primary.withValues(alpha: 0.0),
                      ],
                    ),
                    // Soft right-top ambient light orb sweeping smoothly across top edge.
                    _TopLightOrb(
                      top: -185.h + (80.h * motion),
                      right: -120.w + (85.w * motion),
                      size: 290.w,
                      opacity: reveal,
                      colors: <Color>[
                        AppColors.secondary.withValues(alpha: 0.24),
                        const Color(0xFFEBE4FF).withValues(alpha: 0.16),
                        AppColors.secondary.withValues(alpha: 0.0),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    FadeTransition(
                      opacity: _logoFade,
                      child: SlideTransition(
                        position: _logoSlide,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Container(
                            width: 88.w,
                            height: 88.w,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusLg + 8.r,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.28),
                                  blurRadius: 24.r,
                                  offset: Offset(0, 10.h),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusLg + 8.r,
                              ),
                              child: Image.asset(
                                AssetConstants.appLogo,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    FadeTransition(
                      opacity: _titleFade,
                      child: SlideTransition(
                        position: _titleSlide,
                        child: CommonText(
                          AppConstants.appName,
                          fontSize: 26.sp,
                          color: AppColors.textPrimary,
                          isStylish: true,
                        ),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    FadeTransition(
                      opacity: _taglineFade,
                      child: SlideTransition(
                        position: _taglineSlide,
                        child: CommonText(
                          AppConstants.appTagline,
                          fontSize: 12.5.sp,
                          color: AppColors.textSecondary,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopLightOrb extends StatelessWidget {
  const _TopLightOrb({
    required this.top,
    this.left,
    this.right,
    required this.size,
    required this.opacity,
    required this.colors,
  });

  final double top;
  final double? left;
  final double? right;
  final double size;
  final double opacity;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      width: size,
      height: size,
      child: Opacity(
        opacity: opacity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: colors,
              stops: const <double>[0.0, 0.5, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}
