import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import '../cipher/veil.dart';
import '../env/app_facade.dart';

// ----------------------------------------------------------------------------
// DEVICE AGENT — HTTP facade that wears a real-device User-Agent.
//
// Every outbound request (gateway, GCD re-sync, push image fetch) and the
// WebView itself report the same browser-like UA so the traffic is
// indistinguishable from an ordinary Chrome/Safari session. The version
// fragments are veiled so they do not surface as obvious literals.
// ----------------------------------------------------------------------------

// agentChrome  →  131.0.6778.200
const _chromeBlob = <int>[67, 152, 146, 141, 149, 116, 101, 132, 203, 20, 72, 29, 150, 39];

// agentWebkit  →  537.36
const _webkitBlob = <int>[71, 152, 148, 141, 150, 108];

class DeviceAgent {
  DeviceAgent._();
  static final DeviceAgent instance = DeviceAgent._();

  final http.Client _client = http.Client();
  String _ua = 'Mozilla/5.0';

  String get userAgent => _ua;

  /// Build the UA once, before any request is made.
  Future<void> warmUp() async {
    try {
      final probe = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await probe.androidInfo;
        final chrome = _pick(unveil(_chromeBlob), '131.0.0.0');
        final tag = a.display.isNotEmpty ? a.display : a.id;
        _ua = 'Mozilla/5.0 (Linux; Android ${a.version.sdkInt}; '
            '${a.brand} ${a.model} Build/$tag) '
            'AppleWebKit/537.36 (KHTML, like Gecko) '
            'Chrome/$chrome Mobile Safari/537.36';
      } else {
        final i = await probe.iosInfo;
        final wk = _pick(unveil(_webkitBlob), '537.36');
        final os = i.systemVersion.replaceAll('.', '_');
        _ua = 'Mozilla/5.0 (iPhone; CPU iPhone OS $os like Mac OS X) '
            'AppleWebKit/$wk (KHTML, like Gecko) '
            'Version/${i.systemVersion} Mobile/15E148 Safari/$wk';
      }
    } catch (_) {
      _ua = 'Mozilla/5.0 (Linux; Android 14; Pixel 8) '
          'AppleWebKit/537.36 (KHTML, like Gecko) '
          'Chrome/131.0.0.0 Mobile Safari/537.36';
    }

    // Backend expects the app identity appended after the browser UA, e.g.
    // "... Mobile Safari/537.36 appid/com.x.y appname/Name".
    _ua = '$_ua appid/${AppFacade.bundleId} '
        'appname/${AppFacade.userAgentAppName}';
  }

  String _pick(String value, String fallback) =>
      value.isEmpty ? fallback : value;

  Map<String, String> _stamp(Map<String, String>? headers) {
    final out = <String, String>{'User-Agent': _ua};
    if (headers != null) out.addAll(headers);
    return out;
  }

  Future<http.Response> post(
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) {
    return _client.post(uri, headers: _stamp(headers), body: body);
  }

  Future<http.Response> get(Uri uri, {Map<String, String>? headers}) {
    return _client.get(uri, headers: _stamp(headers));
  }

  Future<http.Response> getAuthorized(Uri uri, String bearer) {
    return _client.get(uri, headers: _stamp({'authorization': 'Bearer $bearer'}));
  }

  void dispose() => _client.close();
}

final deviceAgent = DeviceAgent.instance;
