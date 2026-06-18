import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../contracts/launch_route.dart';

// ----------------------------------------------------------------------------
// VAULT — persistent state for the gray flow.
//
// Plain flags/timestamps live in SharedPreferences; the resolved destination
// and any inbound push URL live in secure storage. The push-prompt gate
// honours three states: granted, OS-blocked (system dialog refused — never
// re-ask), and a snooze window after a manual skip.
// ----------------------------------------------------------------------------

class Vault {
  static const _kRoute = 'route.mode';
  static const _kDestination = 'gw.dest';
  static const _kExpiry = 'gw.expiry';
  static const _kSnooze = 'push.snooze';
  static const _kGranted = 'push.granted';
  static const _kOsBlocked = 'push.osBlocked';
  static const _kInbound = 'push.inbound';

  late final SharedPreferences _prefs;
  final FlutterSecureStorage _safe = const FlutterSecureStorage();

  Future<void> open() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // -- launch route --
  LaunchRoute get route => LaunchRoute.decode(_prefs.getString(_kRoute));
  Future<void> setRoute(LaunchRoute value) =>
      _prefs.setString(_kRoute, value.token);

  // -- resolved destination (secure) --
  Future<String?> readDestination() => _safe.read(key: _kDestination);
  Future<void> writeDestination(String url) =>
      _safe.write(key: _kDestination, value: url);

  // -- destination expiry --
  int? get _expiry => _prefs.getInt(_kExpiry);
  Future<void> setExpiry(int unixSeconds) =>
      _prefs.setInt(_kExpiry, unixSeconds);
  bool get destinationStale {
    final e = _expiry;
    if (e == null) return true;
    return _nowSeconds() >= e;
  }

  // -- push permission state --
  bool get pushGranted => _prefs.getBool(_kGranted) ?? false;
  Future<void> markPushGranted(bool granted) =>
      _prefs.setBool(_kGranted, granted);

  bool get pushOsBlocked => _prefs.getBool(_kOsBlocked) ?? false;
  Future<void> markPushOsBlocked() => _prefs.setBool(_kOsBlocked, true);

  Future<void> snoozePush(int unixSeconds) =>
      _prefs.setInt(_kSnooze, unixSeconds);

  /// True only when the promo screen may still produce a working dialog.
  bool get shouldPromptPush {
    if (pushGranted) return false;
    if (pushOsBlocked) return false;
    final until = _prefs.getInt(_kSnooze);
    if (until == null) return true;
    return _nowSeconds() >= until;
  }

  // -- one-time inbound push URL (secure) --
  Future<void> stashInboundUrl(String url) =>
      _safe.write(key: _kInbound, value: url);

  Future<String?> takeInboundUrl() async {
    final url = await _safe.read(key: _kInbound);
    if (url != null) await _safe.delete(key: _kInbound);
    return url;
  }

  int _nowSeconds() => DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
