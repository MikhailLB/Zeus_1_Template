import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';
import '../env/app_facade.dart';
import '../env/trace_keys.dart';
import 'device_agent.dart';

// ----------------------------------------------------------------------------
// SOURCE RESOLVER — AppsFlyer attribution collector.
//
// Boots the SDK, gathers install attribution + deep link + app-open data, and
// assembles the payload the gateway needs. The install callback can falsely
// report "Organic" on a fresh paid install, so that case triggers a delayed
// GCD re-resolve; the freshest data wins. Attribution fields are forwarded
// verbatim — the backend depends on the full set.
// ----------------------------------------------------------------------------

class SourceResolver {
  AppsflyerSdk? _sdk;
  Map<String, dynamic>? _install;
  Map<String, dynamic>? _deepLink;
  Map<String, dynamic>? _appOpen;

  final Completer<Map<String, dynamic>> _installReady = Completer();
  final Completer<void> _deepLinkReady = Completer();
  bool _booted = false;

  Future<void> boot() async {
    if (_booted) return;
    _booted = true;

    final options = AppsFlyerOptions(
      afDevKey: AppFacade.devKey,
      appId: AppFacade.analyticsAppId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 10,
    );
    final sdk = AppsflyerSdk(options);
    _sdk = sdk;

    sdk.onInstallConversionData((data) async {
      final payload = _coerce(data['payload']) ?? _coerce(data) ?? {};
      final status = payload['af_status']?.toString().toLowerCase();
      if (status == 'organic') {
        await Future.delayed(
          const Duration(seconds: AppFacade.syncRetrySeconds),
        );
        final fresh = await _reResolve();
        _install = fresh ?? payload;
      } else {
        _install = payload;
      }
      if (!_installReady.isCompleted) _installReady.complete(_install!);
    });

    sdk.onAppOpenAttribution((data) {
      _appOpen = _coerce(data['payload']) ?? _coerce(data);
    });

    sdk.onDeepLinking((DeepLinkResult result) {
      final link = result.deepLink;
      if (link != null) _deepLink = _coerce(link.clickEvent);
      if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
    });

    await sdk.initSdk(
      registerConversionDataCallback: true,
      registerOnAppOpenAttributionCallback: true,
      registerOnDeepLinkingCallback: true,
    );
  }

  Map<String, dynamic>? _coerce(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  Future<String?> installId() async {
    try {
      return await _sdk?.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _reResolve() async {
    try {
      final uid = await installId();
      if (uid == null) return null;
      final appId =
          Platform.isIOS ? AppFacade.analyticsAppId : AppFacade.bundleId;
      final url = resolveSyncEndpoint(appId, uid);
      if (url.isEmpty) return null;
      final response = await deviceAgent
          .getAuthorized(Uri.parse(url), AppFacade.devKey)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> awaitInstall(Duration limit) {
    return _installReady.future
        .timeout(limit, onTimeout: () => <String, dynamic>{});
  }

  Future<void> awaitDeepLink() async {
    await _deepLinkReady.future
        .timeout(AppFacade.deepLinkWait, onTimeout: () {});
  }

  /// Merge order: install attribution wins, deep link and app-open only fill
  /// gaps; device-side identity fields always overwrite.
  Future<Map<String, dynamic>> assemblePayload({
    required String locale,
    String? pushToken,
  }) async {
    final payload = <String, dynamic>{};
    final install = _install;
    if (install != null) payload.addAll(install);
    _deepLink?.forEach((k, v) => payload.putIfAbsent(k, () => v));
    _appOpen?.forEach((k, v) => payload.putIfAbsent(k, () => v));

    payload['af_id'] = await installId() ?? '';
    payload['bundle_id'] = AppFacade.bundleId;
    payload['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    payload['store_id'] = AppFacade.storeId;
    payload['locale'] = locale;
    if (pushToken != null && pushToken.isNotEmpty) {
      payload['push_token'] = pushToken;
    }
    final project = AppFacade.messagingProject;
    if (project.isNotEmpty) payload['firebase_project_id'] = project;

    if (kDebugMode) {
      debugPrint('[SourceResolver] payload => ${jsonEncode(payload)}');
    }
    return payload;
  }
}
