import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../common/widgets/common_annotated_region.dart';
import '../../../common/widgets/common_loader.dart';
import '../../../common/widgets/common_text.dart';
import '../../../common/widgets/common_top_backdrop.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/asset_constants.dart';
import '../controllers/splash_controller.dart';

class SplashScreen extends GetView<SplashController> {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonAnnotatedRegion(
      child: Scaffold(
        body: CommonTopBackdrop(
          height: 320.h,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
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
                    SizedBox(height: 20.h),
                    CommonText(
                      AppConstants.appName,
                      fontSize: 26.sp,
                      color: AppColors.textPrimary,
                      isStylish: true,
                    ),
                    SizedBox(height: 8.h),
                    CommonText(
                      AppConstants.appTagline,
                      fontSize: 12.5.sp,
                      color: AppColors.textSecondary,
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 28.h),
                    const CommonLoader(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
