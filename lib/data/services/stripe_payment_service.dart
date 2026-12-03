import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../app/theme/app_colors.dart';
import '../../core/config/stripe_config.dart';
import '../../core/constants/api_constants.dart';
import '../../core/utils/logger.dart';

/// Result returned from a Stripe PaymentSheet checkout attempt.
class StripeCheckoutResult {
  const StripeCheckoutResult._({
    required this.succeeded,
    required this.cancelled,
    this.subscriptionId,
    this.customerId,
    this.planId,
    this.errorMessage,
  });

  const StripeCheckoutResult.success({
    required String subscriptionId,
    required String customerId,
    required String planId,
  }) : this._(
         succeeded: true,
         cancelled: false,
         subscriptionId: subscriptionId,
         customerId: customerId,
         planId: planId,
       );

  const StripeCheckoutResult.cancelled()
    : this._(succeeded: false, cancelled: true);

  const StripeCheckoutResult.failure(String message)
    : this._(succeeded: false, cancelled: false, errorMessage: message);

  final bool succeeded;
  final bool cancelled;
  final String? subscriptionId;
  final String? customerId;
  final String? planId;
  final String? errorMessage;
}

/// Verified active subscription record retrieved from Stripe via Cloudflare Worker.
class StripeVerificationResult {
  const StripeVerificationResult({
    required this.active,
    this.planId = '',
    this.subscriptionId = '',
    this.status = 'none',
    this.errorMessage,
  });

  final bool active;
  final String planId;
  final String subscriptionId;
  final String status;
  final String? errorMessage;
}

/// Handles server-backed Stripe subscription creation, custom-themed native
/// PaymentSheet presentation, and subscription verification / restore.
class StripePaymentService {
  StripePaymentService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: ApiConstants.connectTimeout,
              receiveTimeout: ApiConstants.receiveTimeout,
              sendTimeout: ApiConstants.sendTimeout,
              responseType: ResponseType.json,
            ),
          );

  final Dio _dio;
  bool _stripeInitialized = false;

  Future<void> _ensureStripeInitialized() async {
    if (_stripeInitialized) return;
    final key = StripeConfig.publishableKey.trim();
    if (key.isEmpty) {
      throw StateError('Stripe publishable key is missing.');
    }
    Stripe.publishableKey = key;
    await Stripe.instance.applySettings();
    _stripeInitialized = true;
  }

  Future<StripeCheckoutResult> subscribeWithPaymentSheet({
    required String planId,
    required String customerName,
    required String customerEmail,
  }) async {
    final baseUrl = StripeConfig.resolvedBackendBaseUrl;
    if (baseUrl.isEmpty) {
      return const StripeCheckoutResult.failure(
        'Stripe backend endpoint is not configured.',
      );
    }

    try {
      await _ensureStripeInitialized();

      final createResponse = await _dio.post<dynamic>(
        '$baseUrl/stripe/create-subscription',
        data: <String, dynamic>{
          'plan_id': planId,
          'customer_name': customerName.trim(),
          'customer_email': customerEmail.trim(),
        },
        options: Options(
          headers: const <String, String>{'Content-Type': 'application/json'},
        ),
      );

      final data = createResponse.data;
      if (data is! Map<String, dynamic>) {
        return const StripeCheckoutResult.failure(
          'Unexpected response from payment server.',
        );
      }

      final clientSecret =
          (data['paymentIntentClientSecret'] as String?)?.trim() ?? '';
      final customerId = (data['customerId'] as String?)?.trim() ?? '';
      final ephemeralKey = (data['ephemeralKey'] as String?)?.trim() ?? '';
      final subscriptionId =
          (data['subscriptionId'] as String?)?.trim() ?? '';

      if (clientSecret.isEmpty ||
          customerId.isEmpty ||
          ephemeralKey.isEmpty ||
          subscriptionId.isEmpty) {
        return const StripeCheckoutResult.failure(
          'Incomplete payment initialization payload from server.',
        );
      }

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          merchantDisplayName: StripeConfig.merchantDisplayName,
          paymentIntentClientSecret: clientSecret,
          customerId: customerId,
          customerEphemeralKeySecret: ephemeralKey,
          style: ThemeMode.light,
          appearance: PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: AppColors.primary,
              background: AppColors.background,
              componentBackground: AppColors.surface,
              componentBorder: AppColors.border,
              componentDivider: AppColors.border,
              primaryText: AppColors.textPrimary,
              secondaryText: AppColors.textSecondary,
              componentText: AppColors.textPrimary,
              placeholderText: AppColors.textSecondary,
              icon: AppColors.primary,
              error: AppColors.error,
            ),
            shapes: PaymentSheetShape(
              borderRadius: 16,
              borderWidth: 1,
            ),
            primaryButton: PaymentSheetPrimaryButtonAppearance(
              shapes: PaymentSheetPrimaryButtonShape(blurRadius: 14),
              colors: PaymentSheetPrimaryButtonTheme(
                light: PaymentSheetPrimaryButtonThemeColors(
                  background: AppColors.primary,
                  text: AppColors.surface,
                  border: AppColors.primary,
                ),
              ),
            ),
          ),
          billingDetails: BillingDetails(
            name: customerName.trim(),
            email: customerEmail.trim(),
            address: const Address(
              city: 'Mumbai',
              country: 'IN',
              line1: 'Digital Subscription',
              line2: '',
              postalCode: '400001',
              state: 'MH',
            ),
          ),
        ),
      );

      await Stripe.instance.presentPaymentSheet();

      final verification = await verifySubscription(
        subscriptionId: subscriptionId,
      );
      final resolvedPlanId = verification.planId.isNotEmpty
          ? verification.planId
          : planId;

      return StripeCheckoutResult.success(
        subscriptionId: subscriptionId,
        customerId: customerId,
        planId: resolvedPlanId,
      );
    } on StripeException catch (error) {
      if (error.error.code == FailureCode.Canceled) {
        return const StripeCheckoutResult.cancelled();
      }
      final message =
          error.error.localizedMessage ??
          error.error.message ??
          'Stripe checkout could not be completed.';
      return StripeCheckoutResult.failure(message);
    } on DioException catch (error) {
      return StripeCheckoutResult.failure(_extractDioError(error));
    } catch (error) {
      AppLogger.warning('Stripe checkout failed: $error', tag: 'Stripe');
      return const StripeCheckoutResult.failure(
        'Could not process payment right now. Please try again.',
      );
    }
  }

  Future<StripeVerificationResult> verifySubscription({
    String? subscriptionId,
    String? customerEmail,
  }) async {
    final baseUrl = StripeConfig.resolvedBackendBaseUrl;
    if (baseUrl.isEmpty) {
      return const StripeVerificationResult(
        active: false,
        errorMessage: 'Stripe backend endpoint is not configured.',
      );
    }

    try {
      final response = await _dio.post<dynamic>(
        '$baseUrl/stripe/verify-subscription',
        data: <String, dynamic>{
          if ((subscriptionId ?? '').trim().isNotEmpty)
            'subscription_id': subscriptionId!.trim(),
          if ((customerEmail ?? '').trim().isNotEmpty)
            'customer_email': customerEmail!.trim(),
        },
        options: Options(
          headers: const <String, String>{'Content-Type': 'application/json'},
        ),
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        return const StripeVerificationResult(
          active: false,
          errorMessage: 'Unexpected verification response from server.',
        );
      }

      return StripeVerificationResult(
        active: data['active'] == true,
        planId: (data['planId'] as String?)?.trim() ?? '',
        subscriptionId: (data['subscriptionId'] as String?)?.trim() ?? '',
        status: (data['status'] as String?)?.trim() ?? 'none',
      );
    } on DioException catch (error) {
      return StripeVerificationResult(
        active: false,
        errorMessage: _extractDioError(error),
      );
    } catch (error) {
      AppLogger.warning('Stripe verify failed: $error', tag: 'Stripe');
      return const StripeVerificationResult(
        active: false,
        errorMessage: 'Unable to verify subscription status right now.',
      );
    }
  }

  String _extractDioError(DioException error) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final nested = data['error'];
      if (nested is Map<String, dynamic>) {
        final msg = (nested['message'] as String?)?.trim();
        if (msg != null && msg.isNotEmpty) return msg;
      }
      final topMsg = (data['message'] as String?)?.trim();
      if (topMsg != null && topMsg.isNotEmpty) return topMsg;
    }
    return error.message ?? 'Network error communicating with Stripe backend.';
  }
}
