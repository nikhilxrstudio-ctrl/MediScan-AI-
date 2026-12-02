import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../common/widgets/common_card.dart';
import '../../../../common/widgets/common_svg_icon.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../core/constants/asset_constants.dart';

class SelectedFilePreviewCard extends StatelessWidget {
  const SelectedFilePreviewCard({
    super.key,
    required this.fileName,
    required this.fileSize,
    required this.onRemove,
    this.isEnabled = true,
  });

  final String fileName;
  final String fileSize;
  final VoidCallback onRemove;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      backgroundColor: AppColors.primaryTint,
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      child: Row(
        children: <Widget>[
          CommonSvgIcon(
            AssetConstants.icReport,
            size: 26.sp,
            color: AppColors.primary,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CommonText(
                  fileName,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  maxLines: 1,
                ),
                SizedBox(height: 2.h),
                CommonText(
                  fileSize,
                  fontSize: 11.sp,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: isEnabled ? onRemove : null,
            icon: Icon(
              CupertinoIcons.xmark,
              size: 20.sp,
              color: AppColors.error,
            ),
            tooltip: 'Remove file',
          ),
        ],
      ),
    );
  }
}
