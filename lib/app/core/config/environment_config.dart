/// Environment Configuration for Keycloak Authentication
///
/// Purpose: Centralized configuration for different environments
/// - Reads sensitive credentials from .env file
/// - Development and Production settings
/// - Session timeout configurations
library;

import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment types
enum Environment { development, production }

/// Environment Configuration
///
/// IMPORTANT: Call `await EnvironmentConfig.load()` in main() before runApp()
class EnvironmentConfig {
  static bool _isLoaded = false;
  static String? _activeAuthRealm;

  /// Load environment variables from .env file
  /// Must be called before accessing any config values
  static Future<void> load() async {
    if (_isLoaded) return;
    await dotenv.load(fileName: '.env');
    _isLoaded = true;
  }

  /// Current environment - defaults to development
  static Environment get current {
    final envString = dotenv.env['ENVIRONMENT'] ?? 'development';
    return Environment.values.firstWhere(
      (e) => e.name == envString,
      orElse: () => Environment.development,
    );
  }

  /// Human-readable server tier shown in the application UI.
  ///
  /// The existing ENVIRONMENT setting is the single source of truth so the
  /// label cannot drift away from the endpoints selected below.
  static String get serverLabel =>
      current == Environment.production ? 'LIVE' : 'DEMO';

  /// Whether this build is configured to use the live server tier.
  static bool get isLive => current == Environment.production;

  /// Get environment-specific value with prefix (DEV_ or PROD_)
  static String _getEnvValue(String key) {
    final prefix = current == Environment.development ? 'DEV' : 'PROD';
    return dotenv.env['${prefix}_$key'] ?? '';
  }

  /// Selects the authenticated realm for runtime routing and token refresh.
  static void setActiveAuthRealm(String? realm) {
    final normalized = realm?.trim().toLowerCase();
    _activeAuthRealm = normalized == 'backoffice' ? 'backoffice' : 'portal';
  }

  /// Active authenticated realm. Defaults to portal for backward compatibility.
  static String get activeAuthRealm => _activeAuthRealm ?? 'portal';

  /// Portal Keycloak base URL from .env.
  static String get portalKeycloakUrl => _getEnvValue('KEYCLOAK_URL');

  /// Backoffice Keycloak base URL from .env.
  static String get backofficeKeycloakUrl =>
      _getEnvValue('BACKOFFICE_KEYCLOAK_URL');

  /// Keycloak base URL for the active authenticated realm.
  static String get keycloakUrl =>
      isPortalRealm ? portalKeycloakUrl : backofficeKeycloakUrl;

  /// Backend API Base URL from .env
  static String get baseUrl => _getEnvValue('BASE_URL');

  /// Certification follows the selected server tier, like every other API.
  /// Change ENVIRONMENT between development and production to switch it.
  static String get certificationBaseUrl => baseUrl;

  /// Portal Keycloak realm from .env.
  static String get portalRealm => _getEnvValue('KEYCLOAK_REALM');

  /// Backoffice Keycloak realm from .env.
  static String get backofficeRealm => _getEnvValue('BACKOFFICE_REALM');

  /// Keycloak realm for the active authenticated realm.
  static String get realm => isPortalRealm ? portalRealm : backofficeRealm;

  /// True when the current authenticated user is in the legacy portal realm.
  static bool get isPortalRealm => activeAuthRealm == 'portal';

  /// True when the current authenticated user is in backoffice/staff realm.
  static bool get isBackofficeRealm => activeAuthRealm == 'backoffice';

  /// Portal Keycloak client ID from .env.
  static String get portalClientId => _getEnvValue('KEYCLOAK_CLIENT_ID');

  /// Backoffice Keycloak client ID from .env.
  static String get backofficeClientId => _getEnvValue('BACKOFFICE_CLIENT_ID');

  /// Keycloak client ID for the active authenticated realm.
  static String get clientId =>
      isPortalRealm ? portalClientId : backofficeClientId;

  /// Portal Keycloak client secret from .env.
  static String get portalClientSecret =>
      _getEnvValue('KEYCLOAK_CLIENT_SECRET');

  /// Backoffice Keycloak client secret from .env.
  static String get backofficeClientSecret =>
      _getEnvValue('BACKOFFICE_CLIENT_SECRET');

  /// Keycloak client secret for the active authenticated realm.
  static String get clientSecret =>
      isPortalRealm ? portalClientSecret : backofficeClientSecret;

  /// Portal token endpoint URL.
  static String get portalTokenUrl =>
      '$portalKeycloakUrl/realms/$portalRealm/protocol/openid-connect/token';

  /// Backoffice token endpoint URL.
  static String get backofficeTokenUrl =>
      '$backofficeKeycloakUrl/realms/$backofficeRealm/protocol/openid-connect/token';

  /// Token endpoint URL for the active authenticated realm.
  static String get tokenUrl =>
      isPortalRealm ? portalTokenUrl : backofficeTokenUrl;

  static bool get hasBackofficeAuthConfig =>
      backofficeKeycloakUrl.isNotEmpty &&
      backofficeRealm.isNotEmpty &&
      backofficeClientId.isNotEmpty;

  /// User info endpoint URL
  static String get userInfoUrl =>
      '$keycloakUrl/realms/$realm/protocol/openid-connect/userinfo';

  /// Logout endpoint URL
  static String get logoutUrl =>
      '$keycloakUrl/realms/$realm/protocol/openid-connect/logout';

  /// Session timeout
  static const Duration sessionTimeout = Duration(minutes: 5);

  /// Access token lifetime
  static const Duration accessTokenLifetime = Duration(minutes: 5);

  /// Refresh token lifetime
  static const Duration refreshTokenLifetime = Duration(days: 1);

  /// Maximum retry attempts for network requests
  static const int maxRetryAttempts = 3;

  /// Delay between retry attempts
  static const Duration retryDelay = Duration(seconds: 2);
}
