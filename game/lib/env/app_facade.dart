import 'gateway_addr.dart';
import 'trace_keys.dart';

// ----------------------------------------------------------------------------
// APP FACADE — single read-only entry point for app-wide constants.
//
// Identity values are plain (they already appear in the manifest / store).
// Credentials resolve lazily through the veiled getters so plaintext never
// lands in a const string literal.
// ----------------------------------------------------------------------------

class AppFacade {
  const AppFacade._();

  static const String bundleId = 'com.silveroak.zeusrising';
  static const String storeId = 'com.silveroak.zeusrising';
  static const String displayName = 'Zeus Rising';

  // Token appended to the User-Agent (`appname/...`); must be space-free.
  static const String userAgentAppName = 'ZeusRising';

  // App Store numeric id — iOS only, intentionally blank for Android.
  static const String analyticsAppId = '';

  static String get gatewayUrl => resolveGateway();
  static String get devKey => resolveDevKey();
  static String get messagingProject => resolveMessagingProject();

  // Public legal pages (shown both in-game and inside the shell).
  static const String privacyUrl =
      'https://zeusriising.com/privacy-policy.html';
  static const String supportUrl = 'https://zeusriising.com/support.html';

  // Re-prompt for push three days after a skip.
  static const int pushSnoozeSeconds = 259200;

  // Delay before the GCD re-resolve when attribution returns Organic.
  static const int syncRetrySeconds = 5;

  static const Duration gatewayTimeout = Duration(seconds: 15);
  static const Duration firstAttributionWait = Duration(seconds: 30);
  static const Duration returningAttributionWait = Duration(seconds: 10);
  static const Duration deepLinkWait = Duration(seconds: 5);
}
