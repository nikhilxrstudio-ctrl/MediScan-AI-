import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/device_action_service.dart';
import 'common_bottom_sheet.dart';
import 'common_button.dart';
import 'common_text.dart';
import 'common_text_field.dart';

/// Shared bottom sheet allowing the user to configure, update, or remove
/// their own Gemini API key stored securely on the device.
class GeminiApiKeyBottomSheet extends StatefulWidget {
  const GeminiApiKeyBottomSheet({
    super.key,
    required this.onSaveKey,
    this.onClearKey,
    this.onOpenAiStudio,
    this.hasUserKey = false,
    this.maskedCurrentKey,
    this.reasonMessage,
  });

  final Future<void> Function(String apiKey) onSaveKey;
  final Future<void> Function()? onClearKey;
  final Future<void> Function()? onOpenAiStudio;
  final bool hasUserKey;
  final String? maskedCurrentKey;
  final String? reasonMessage;

  /// Opens the sheet and resolves to `true` if the user saved or cleared a key.
  static Future<bool> show({
    required Future<void> Function(String apiKey) onSaveKey,
    Future<void> Function()? onClearKey,
    Future<void> Function()? onOpenAiStudio,
    bool hasUserKey = false,
    String? maskedCurrentKey,
    String? reasonMessage,
  }) async {
    final updated = await CommonBottomSheet.show<bool>(
      child: GeminiApiKeyBottomSheet(
        onSaveKey: onSaveKey,
        onClearKey: onClearKey,
        onOpenAiStudio: onOpenAiStudio,
        hasUserKey: hasUserKey,
        maskedCurrentKey: maskedCurrentKey,
        reasonMessage: reasonMessage,
      ),
    );
    return updated == true;
  }

  @override
  State<GeminiApiKeyBottomSheet> createState() =>
      _GeminiApiKeyBottomSheetState();
}

class _GeminiApiKeyBottomSheetState extends State<GeminiApiKeyBottomSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _apiKeyController = TextEditingController();

  bool _isBusy = false;
  String? _actionError;

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  String? _validateApiKey(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Please enter your Gemini API key.';
    }
    if (trimmed.length < 20 || RegExp(r'\s').hasMatch(trimmed)) {
      return 'Enter a valid Gemini API key without spaces.';
    }
    return null;
  }

  Future<void> _handleSave() async {
    if (_isBusy) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isBusy = true;
      _actionError = null;
    });

    try {
      await widget.onSaveKey(_apiKeyController.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _actionError = 'Could not save your API key. Please try again.';
      });
    }
  }

  Future<void> _handleClear() async {
    final clearCallback = widget.onClearKey;
    if (_isBusy || clearCallback == null) return;

    setState(() {
      _isBusy = true;
      _actionError = null;
    });

    try {
      await clearCallback();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _actionError = 'Could not remove saved API key. Please try again.';
      });
    }
  }

  Future<void> _handleOpenAiStudio() async {
    if (widget.onOpenAiStudio != null) {
      await widget.onOpenAiStudio!();
      return;
    }
    await DeviceActionService().openExternalUrl(AppConstants.geminiAiStudioUrl);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hasReason = (widget.reasonMessage ?? '').trim().isNotEmpty;
    final maskedKey = (widget.maskedCurrentKey ?? '').trim();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 56.w,
                height: 56.w,
                decoration: const BoxDecoration(
                  color: AppColors.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    CupertinoIcons.lock_shield_fill,
                    size: 26.sp,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            SizedBox(height: 14.h),
            CommonText(
              'Gemini API Key',
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 6.h),
            CommonText(
              hasReason
                  ? widget.reasonMessage!.trim()
                  : 'Enter your personal Google Gemini API key. It stays encrypted on your device and is never shared publicly.',
              fontSize: 12.sp,
              color: hasReason ? AppColors.error : AppColors.textSecondary,
              textAlign: TextAlign.center,
              height: 1.45,
            ),
            if (widget.hasUserKey && maskedKey.isNotEmpty) ...<Widget>[
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDimensions.md,
                  vertical: 9.h,
                ),
                decoration: BoxDecoration(
                  color: AppColors.successTint,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      CupertinoIcons.checkmark_seal_fill,
                      size: 16.sp,
                      color: AppColors.success,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: CommonText(
                        'Saved key: $maskedKey',
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 16.h),
            Form(
              key: _formKey,
              child: CommonTextField(
                controller: _apiKeyController,
                label: 'Google Gemini API Key',
                hint: 'Paste key starting with AIza...',
                isPassword: true,
                textInputAction: TextInputAction.done,
                prefixIcon: Icon(
                  CupertinoIcons.sparkles,
                  size: 18.sp,
                  color: AppColors.primary,
                ),
                validator: _validateApiKey,
              ),
            ),
            if (_actionError != null) ...<Widget>[
              SizedBox(height: 8.h),
              CommonText(
                _actionError!,
                fontSize: 11.5.sp,
                color: AppColors.error,
              ),
            ],
            SizedBox(height: 8.h),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _isBusy ? null : _handleOpenAiStudio,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(
                  CupertinoIcons.arrow_up_right_square,
                  size: 15.sp,
                  color: AppColors.primary,
                ),
                label: CommonText(
                  'Get a free Gemini API key in Google AI Studio',
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
            SizedBox(height: 16.h),
            CommonButton(
              title: widget.hasUserKey ? 'Update & Continue' : 'Save & Continue',
              icon: CupertinoIcons.checkmark_alt,
              isLoading: _isBusy,
              onPressed: _handleSave,
            ),
            if (widget.hasUserKey && widget.onClearKey != null) ...<Widget>[
              SizedBox(height: 10.h),
              CommonButton(
                title: 'Remove Saved Key',
                variant: CommonButtonVariant.secondary,
                isEnabled: !_isBusy,
                onPressed: _handleClear,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
