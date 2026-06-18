import '../cipher/veil.dart';

// ----------------------------------------------------------------------------
// GATEWAY ADDRESS — obfuscated config endpoint.
//
// The gateway is the backend that rules portal (WebView) vs native (game).
// Its host is the most sensitive value in the binary, so it ships split into
// two blobs and is reassembled only at call time.
//
// Regenerate after a seed change:  dart run tool/seal_secrets.dart
// ----------------------------------------------------------------------------

// gatewayHost  →  https://zeusriising.com
const _host = <int>[
  26, 223, 215, 211, 214, 96, 124, 156, 134, 73, 19, 92,
  212, 126, 185, 6, 169, 16, 29, 196, 165, 87, 170
];

// gatewayPath  →  /config.php
const _path = <int>[93, 200, 204, 205, 195, 51, 52, 157, 140, 68, 22];

/// Full POST URL for the config request. Empty if blobs are not yet filled.
String resolveGateway() {
  final host = unveil(_host);
  if (host.isEmpty) return '';
  return host + unveil(_path);
}
