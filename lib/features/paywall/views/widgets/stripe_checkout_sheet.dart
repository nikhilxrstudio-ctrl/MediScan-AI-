import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../common/widgets/common_bottom_sheet.dart';
import '../../../../common/widgets/common_button.dart';
import '../../../../common/widgets/common_text.dart';
import '../../../../common/widgets/common_text_field.dart';
import '../../controllers/paywall_controller.dart';

typedef CheckoutCardFieldBuilder = Widget Function(
  ValueChanged<bool> onCardCompleteChanged,
);

/// Custom MediVault AI single-step checkout bottom sheet collecting billing
/// details and encrypted card input via Stripe [CardField] inside MediVault UI.
class StripeCheckoutSheet extends StatefulWidget {
  const StripeCheckoutSheet({
    super.key,
    required this.tier,
    required this.cycle,
    required this.initialName,
    required this.initialEmail,
    required this.onPrepareSdk,
    required this.onConfirmPay,
    this.cardFieldBuilder,
  });

  final PaywallTier tier;
  final PaywallBillingCycle cycle;
  final String initialName;
  final String initialEmail;
  final Future<void> Function() onPrepareSdk;
  final Future<void> Function(String name, String email) onConfirmPay;
  final CheckoutCardFieldBuilder? cardFieldBuilder;

  static Future<void> show({
    required PaywallTier tier,
    required PaywallBillingCycle cycle,
    required String initialName,
    required String initialEmail,
    required Future<void> Function() onPrepareSdk,
    required Future<void> Function(String name, String email) onConfirmPay,
    CheckoutCardFieldBuilder? cardFieldBuilder,
    String title = 'Complete Subscription',
  }) {
    return CommonBottomSheet.show<void>(
      title: title,
      child: StripeCheckoutSheet(
        tier: tier,
        cycle: cycle,
        initialName: initialName,
        initialEmail: initialEmail,
        onPrepareSdk: onPrepareSdk,
        onConfirmPay: onConfirmPay,
        cardFieldBuilder: cardFieldBuilder,
      ),
    );
  }

  @override
  State<StripeCheckoutSheet> createState() => _StripeCheckoutSheetState();
}

class _StripeCheckoutSheetState extends State<StripeCheckoutSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final Future<void> _sdkReadyFuture;

  bool _isCardComplete = false;
  String? _cardValidationError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _emailController = TextEditingController(text: widget.initialEmail);
    _sdkReadyFuture = widget.onPrepareSdk();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _onCardCompleteChanged(bool complete) {
    if (!mounted) return;
    setState(() {
      _isCardComplete = complete;
      if (complete) {
        _cardValidationError = null;
      }
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!_isCardComplete) {
      setState(() {
        _cardValidationError =
            'Please enter a valid card number, expiry (MM/YY), and CVC.';
      });
    }
    if (!formValid || !_isCardComplete) return;

    setState(() {
      _isSubmitting = true;
      _cardValidationError = null;
    });
    try {
      await widget.onConfirmPay(
        _nameController.text.trim(),
        _emailController.text.trim(),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final compactPeriod = widget.cycle.periodSuffix.replaceAll(' ', '');
    final price = widget.tier.priceFor(widget.cycle);

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: EdgeInsets.all(13.w),
              decoration: BoxDecoration(
                color: AppColors.secondaryTint,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(11.r),
                    ),
                    child: Icon(
                      CupertinoIcons.sparkles,
                      color: AppColors.surface,
                      size: 20.sp,
                    ),
                  ),
                  SizedBox(width: 11.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        CommonText(
                          '${widget.tier.name} (${widget.cycle.label})',
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        SizedBox(height: 2.h),
                        CommonText(
                          widget.tier.captionFor(widget.cycle),
                          fontSize: 11.sp,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  CommonText(
                    '$price$compactPeriod',
                    fontSize: 15.5.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            CommonTextField(
              controller: _nameController,
              label: 'Full Name',
              hint: 'Enter your name for receipt',
              textInputAction: TextInputAction.next,
              prefixIcon: Icon(
                CupertinoIcons.person,
                size: 18.sp,
                color: AppColors.textSecondary,
              ),
              validator: (value) {
                if (value == null || value.trim().length < 2) {
                  return 'Please enter your name.';
                }
                return null;
              },
            ),
            SizedBox(height: 10.h),
            CommonTextField(
              controller: _emailController,
              label: 'Email Address',
              hint: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              prefixIcon: Icon(
                CupertinoIcons.mail,
                size: 18.sp,
                color: AppColors.textSecondary,
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (!text.contains('@') || !text.contains('.')) {
                  return 'Please enter a valid email address.';
                }
                return null;
              },
            ),
            SizedBox(height: 12.h),
            Row(
              children: <Widget>[
                Expanded(
                  child: CommonText(
                    'Card Details',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    maxLines: 1,
                  ),
                ),
                SizedBox(width: 8.w),
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 2.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusPill,
                      ),
                    ),
                    child: CommonText(
                      'Visa • Mastercard • RuPay',
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            FutureBuilder<void>(
              future: _sdkReadyFuture,
              builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return Container(
                    height: 52.h,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: SizedBox(
                      width: 20.w,
                      height: 20.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Container(
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: AppColors.errorTint,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.35),
                      ),
                    ),
                    child: CommonText(
                      'Unable to initialize card input right now. Please try again.',
                      fontSize: 11.5.sp,
                      color: AppColors.error,
                    ),
                  );
                }

                if (widget.cardFieldBuilder != null) {
                  return widget.cardFieldBuilder!(_onCardCompleteChanged);
                }

                return CardField(
                  enablePostalCode: false,
                  countryCode: 'IN',
                  androidPlatformViewRenderType:
                      AndroidPlatformViewRenderType.expensiveAndroidView,
                  cursorColor: AppColors.primary,
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 12.h,
                    ),
                    hintStyle: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textSecondary,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      borderSide: BorderSide(
                        color: _cardValidationError != null
                            ? AppColors.error
                            : AppColors.border,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.4,
                      ),
                    ),
                  ),
                  onCardChanged: (CardFieldInputDetails? details) {
                    _onCardCompleteChanged(details?.complete ?? false);
                  },
                );
              },
            ),
            if (_cardValidationError != null) ...<Widget>[
              SizedBox(height: 6.h),
              CommonText(
                _cardValidationError!,
                fontSize: 11.sp,
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ],
            SizedBox(height: 15.h),
            CommonButton(
              title: 'Pay $price Securely',
              icon: CupertinoIcons.lock_shield_fill,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
            SizedBox(height: 9.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  CupertinoIcons.lock_fill,
                  size: 12.sp,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: 5.w),
                Flexible(
                  child: CommonText(
                    'SSL encrypted card checkout powered by Stripe',
                    fontSize: 11.sp,
                    color: AppColors.textSecondary,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom MediVault AI restore sheet allowing users to verify an existing
/// Stripe subscription using their checkout email.
class StripeRestoreSheet extends StatefulWidget {
  const StripeRestoreSheet({
    super.key,
    required this.initialEmail,
    required this.onRestore,
  });

  final String initialEmail;
  final Future<void> Function(String email) onRestore;

  static Future<void> show({
    required String initialEmail,
    required Future<void> Function(String email) onRestore,
  }) {
    return CommonBottomSheet.show<void>(
      title: 'Restore Subscription',
      child: StripeRestoreSheet(
        initialEmail: initialEmail,
        onRestore: onRestore,
      ),
    );
  }

  @override
  State<StripeRestoreSheet> createState() => _StripeRestoreSheetState();
}

class _StripeRestoreSheetState extends State<StripeRestoreSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      await widget.onRestore(_emailController.text.trim());
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CommonText(
              'Enter the email used during Stripe checkout to verify and restore your MediVault plan.',
              fontSize: 12.5.sp,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 14.h),
            CommonTextField(
              controller: _emailController,
              label: 'Checkout Email',
              hint: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              prefixIcon: Icon(
                CupertinoIcons.mail,
                size: 18.sp,
                color: AppColors.textSecondary,
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (!text.contains('@') || !text.contains('.')) {
                  return 'Please enter a valid email address.';
                }
                return null;
              },
            ),
            SizedBox(height: 16.h),
            CommonButton(
              title: 'Verify & Restore Plan',
              icon: CupertinoIcons.arrow_counterclockwise,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
