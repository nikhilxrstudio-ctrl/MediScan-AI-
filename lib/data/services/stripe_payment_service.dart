import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../app/theme/app_colors.dart';
import '../../core/config/stripe_config.dart';
import '../../core/constants/api_constants.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/logger.dart';

/// Result returned from a Stripe subscription checkout attempt.
class StripeCheckoutResult {
  const StripeCheckoutResult._({
    required this.succeeded,
    required this.cancelled,
    this.subscriptionId,
    this.customerId,
    this.planId,
    this.startedAt,
    this.expiresAt,
    this.errorMessage,
  });

  const StripeCheckoutResult.success({
    required String subscriptionId,
    required String customerId,
    required String planId,
    DateTime? startedAt,
    DateTime? expiresAt,
  }) : this._(
         succeeded: true,
         cancelled: false,
         subscriptionId: subscriptionId,
         customerId: customerId,
         planId: planId,
         startedAt: startedAt,
         expiresAt: expiresAt,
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
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final String? errorMessage;
}

/// Verified active subscription record retrieved from Stripe via Cloudflare Worker.
class StripeVerificationResult {
  const StripeVerificationResult({
    required this.active,
    this.planId = '',
    this.subscriptionId = '',
    this.status = 'none',
    this.startedAt,
    this.expiresAt,
    this.errorMessage,
  });

  final bool active;
  final String planId;
  final String subscriptionId;
  final String status;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final String? errorMessage;
}

/// Result returned from canceling a Stripe subscription via Cloudflare Worker.
class StripeCancellationResult {
  const StripeCancellationResult({
    required this.succeeded,
    this.subscriptionId = '',
    this.status = 'canceled',
    this.errorMessage,
  });

  final bool succeeded;
  final String subscriptionId;
  final String status;
  final String? errorMessage;
}

class _SubscriptionIntentPayload {
  const _SubscriptionIntentPayload({
    required this.subscriptionId,
    required this.customerId,
    required this.ephemeralKey,
    required this.clientSecret,
    this.alreadyPaid = false,
    this.startedAt,
    this.expiresAt,
  });

  final String subscriptionId;
  final String customerId;
  final String ephemeralKey;
  final String clientSecret;
  final bool alreadyPaid;
  final DateTime? startedAt;
  final DateTime? expiresAt;
}

/// Handles server-backed Stripe subscription creation, custom in-app card
/// confirmation (`CardField`), and subscription verification / restore.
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

  Future<void> ensureInitialized() async {
    if (_stripeInitialized) return;
    final key = StripeConfig.publishableKey.trim();
    if (key.isEmpty) {
      throw StateError('Stripe publishable key is missing.');
    }
    Stripe.publishableKey = key;
    await Stripe.instance.applySettings();
    _stripeInitialized = true;
  }

  /// Completes checkout inside MediVault AI's custom sheet UI using the
  /// embedded Stripe [CardField] and `Stripe.instance.confirmPayment`.
  Future<StripeCheckoutResult> subscribeWithCard({
    required String planId,
    required String customerName,
    required String customerEmail,
    String? currentSubscriptionId,
  }) async {
    return _runSubscriptionCheckout(
      planId: planId,
      customerName: customerName,
      customerEmail: customerEmail,
      currentSubscriptionId: currentSubscriptionId,
      confirmAction: (_SubscriptionIntentPayload intent) async {
        if (intent.alreadyPaid || intent.clientSecret.isEmpty) {
          return;
        }
        final paymentIntent = await Stripe.instance.confirmPayment(
          paymentIntentClientSecret: intent.clientSecret,
          data: PaymentMethodParams.card(
            paymentMethodData: PaymentMethodData(
              billingDetails: _buildIndiaBillingDetails(
                customerName: customerName,
                customerEmail: customerEmail,
              ),
            ),
          ),
        );

        if (paymentIntent.status != PaymentIntentsStatus.Succeeded &&
            paymentIntent.status != PaymentIntentsStatus.Processing) {
          throw const StripeException(
            error: LocalizedErrorMessage(
              code: FailureCode.Failed,
              localizedMessage:
                  'Payment was not completed. Please check your card and try again.',
            ),
          );
        }
      },
    );
  }

  /// Presents Stripe's pre-built PaymentSheet (supporting Link / wallets).
  Future<StripeCheckoutResult> subscribeWithPaymentSheet({
    required String planId,
    required String customerName,
    required String customerEmail,
    String? currentSubscriptionId,
  }) async {
    return _runSubscriptionCheckout(
      planId: planId,
      customerName: customerName,
      customerEmail: customerEmail,
      currentSubscriptionId: currentSubscriptionId,
      confirmAction: (_SubscriptionIntentPayload intent) async {
        if (intent.alreadyPaid || intent.clientSecret.isEmpty) {
          return;
        }
        await Stripe.instance.initPaymentSheet(
          paymentSheetParameters: SetupPaymentSheetParameters(
            merchantDisplayName: StripeConfig.merchantDisplayName,
            paymentIntentClientSecret: intent.clientSecret,
            customerId: intent.customerId,
            customerEphemeralKeySecret: intent.ephemeralKey,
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
              shapes: PaymentSheetShape(borderRadius: 16, borderWidth: 1),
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
            billingDetails: _buildIndiaBillingDetails(
              customerName: customerName,
              customerEmail: customerEmail,
            ),
          ),
        );
        await Stripe.instance.presentPaymentSheet();
      },
    );
  }

  Future<StripeCheckoutResult> _runSubscriptionCheckout({
    required String planId,
    required String customerName,
    required String customerEmail,
    String? currentSubscriptionId,
    required Future<void> Function(_SubscriptionIntentPayload intent) confirmAction,
  }) async {
    final baseUrl = StripeConfig.resolvedBackendBaseUrl;
    if (baseUrl.isEmpty) {
      return const StripeCheckoutResult.failure(
        'Stripe backend endpoint is not configured.',
      );
    }

    try {
      await ensureInitialized();

      final createResponse = await _dio.post<dynamic>(
        '$baseUrl/stripe/create-subscription',
        data: <String, dynamic>{
          'plan_id': planId,
          'customer_name': customerName.trim(),
          'customer_email': customerEmail.trim(),
          if ((currentSubscriptionId ?? '').trim().isNotEmpty)
            'current_subscription_id': currentSubscriptionId!.trim(),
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
      final alreadyPaid = data['alreadyPaid'] == true;
      final createdStartedAt = _parseUnixSeconds(data['currentPeriodStart']);
      final createdExpiresAt = _parseUnixSeconds(data['currentPeriodEnd']);

      if ((!alreadyPaid && clientSecret.isEmpty) ||
          customerId.isEmpty ||
          ephemeralKey.isEmpty ||
          subscriptionId.isEmpty) {
        return const StripeCheckoutResult.failure(
          'Incomplete payment initialization payload from server.',
        );
      }

      await confirmAction(
        _SubscriptionIntentPayload(
          subscriptionId: subscriptionId,
          customerId: customerId,
          ephemeralKey: ephemeralKey,
          clientSecret: clientSecret,
          alreadyPaid: alreadyPaid,
          startedAt: createdStartedAt,
          expiresAt: createdExpiresAt,
        ),
      );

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
        startedAt: verification.startedAt ?? createdStartedAt,
        expiresAt: verification.expiresAt ?? createdExpiresAt,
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

  BillingDetails _buildIndiaBillingDetails({
    required String customerName,
    required String customerEmail,
  }) {
    return BillingDetails(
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
    );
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
        startedAt: _parseUnixSeconds(data['currentPeriodStart']),
        expiresAt: _parseUnixSeconds(data['currentPeriodEnd']),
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

  Future<StripeCancellationResult> cancelSubscription({
    String? subscriptionId,
    String? customerEmail,
  }) async {
    final baseUrl = StripeConfig.resolvedBackendBaseUrl;
    if (baseUrl.isEmpty) {
      return const StripeCancellationResult(
        succeeded: false,
        errorMessage: 'Stripe backend endpoint is not configured.',
      );
    }

    try {
      final response = await _dio.post<dynamic>(
        '$baseUrl/stripe/cancel-subscription',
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
        return const StripeCancellationResult(
          succeeded: false,
          errorMessage: 'Unexpected cancellation response from server.',
        );
      }

      return StripeCancellationResult(
        succeeded: data['canceled'] == true || data['status'] == 'canceled',
        subscriptionId: (data['subscriptionId'] as String?)?.trim() ?? '',
        status: (data['status'] as String?)?.trim() ?? 'canceled',
      );
    } on DioException catch (error) {
      return StripeCancellationResult(
        succeeded: false,
        errorMessage: _extractDioError(error),
      );
    } catch (error) {
      AppLogger.warning('Stripe cancel failed: $error', tag: 'Stripe');
      return const StripeCancellationResult(
        succeeded: false,
        errorMessage: 'Unable to cancel subscription right now.',
      );
    }
  }

  /// Fetches live Stripe subscription status/dates for the stored ID or email
  /// and reconciles [storage] without modifying unrelated local preferences.
  Future<bool> syncSubscriptionToStorage(StorageService? storage) async {
    if (storage == null) return false;
    final subId = storage.getProSubscriptionId();
    final email = storage.getProCustomerEmail();
    if (subId.isEmpty && email.isEmpty) return false;

    final result = await verifySubscription(
      subscriptionId: subId.isNotEmpty ? subId : null,
      customerEmail: email.isNotEmpty ? email : null,
    );
    if (result.errorMessage != null) return false;

    if (result.active) {
      final currentPlan = storage.getProSubscriptionPlanId();
      final resolvedPlanId = result.planId.isNotEmpty
          ? result.planId
          : currentPlan;
      if (resolvedPlanId.isEmpty) return false;

      await storage.saveStripeSubscriptionDetails(
        planId: resolvedPlanId,
        subscriptionId: result.subscriptionId,
        startedAt: result.startedAt ?? storage.getProSubscriptionStartedAt(),
        expiresAt: result.expiresAt ?? storage.getProSubscriptionExpiresAt(),
      );
      return true;
    }

    if (result.status == 'canceled') {
      await storage.clearProSubscription();
      return true;
    }

    return false;
  }

  DateTime? _parseUnixSeconds(Object? rawValue) {
    if (rawValue is num && rawValue > 0) {
      return DateTime.fromMillisecondsSinceEpoch((rawValue * 1000).round());
    }
    if (rawValue is String) {
      final parsed = double.tryParse(rawValue.trim());
      if (parsed != null && parsed > 0) {
        return DateTime.fromMillisecondsSinceEpoch((parsed * 1000).round());
      }
    }
    return null;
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
