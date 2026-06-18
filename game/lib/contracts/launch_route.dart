/// Which experience the app should resolve to on a given launch.
///
/// - [portal]    returning user previously routed to the WebView shell
/// - [native]    returning user previously routed to the native game
/// - [undecided] first launch — the gateway has not yet ruled
enum LaunchRoute {
  portal,
  native,
  undecided;

  static LaunchRoute decode(String? raw) {
    return switch (raw) {
      'portal' => LaunchRoute.portal,
      'native' => LaunchRoute.native,
      _ => LaunchRoute.undecided,
    };
  }

  String get token => name;
}
