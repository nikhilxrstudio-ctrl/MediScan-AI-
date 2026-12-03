import 'ai_config.dart';

/// Centralized Stripe client configuration.
///
/// SECURITY NOTE:
/// Only the Stripe Publishable Key (`pk_...`) is used in the client app.
/// The Stripe Secret Key (`sk_...`) lives strictly server-side inside
/// `backend/cloudflare-worker/` (`STRIPE_SECRET_KEY`).
abstract final class StripeConfig {
  static const String merchantDisplayName = 'MediVault AI';

  static const String publishableKey = String.fromEnvironment(
    'STRIPE_PUBLISHABLE_KEY',
    defaultValue:
        'pk_test_51UiWYZIBIpNPL3dO3vRUL4I1Uc55459jYGenFlYe4iqAD4qRj1X9pSTRDcirB2qMLqxO0B0u2NIEks0ourZqx9S600RUeFmbGv',
  );

  static const String backendOverrideUrl = String.fromEnvironment(
    'STRIPE_BACKEND_URL',
    defaultValue: '',
  );

  static String get resolvedBackendBaseUrl {
    final override = AiConfig.normalizeProxyUrl(backendOverrideUrl);
    if (override.isNotEmpty) return override;
    return AiConfig.normalizedProxyUrl;
  }

  static bool get isConfigured =>
      publishableKey.trim().isNotEmpty && resolvedBackendBaseUrl.isNotEmpty;
}
