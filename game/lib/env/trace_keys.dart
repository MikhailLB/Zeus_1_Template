import '../cipher/veil.dart';

// ----------------------------------------------------------------------------
// TRACE KEYS — obfuscated attribution + messaging credentials.
//
// All values are veiled byte blobs (see lib/cipher/veil.dart). Never inline a
// plaintext dev key or project number. Regenerate the blobs whenever the seed
// phrase changes:  dart run tool/seal_secrets.dart
// ----------------------------------------------------------------------------

// traceDevKey  →  AppsFlyer dev key
const _devKey = <int>[
  36, 196, 245, 246, 194, 18, 102, 213, 155, 125, 17,
  121, 144, 115, 190, 17, 171, 58, 52, 161, 183, 111
];

// messagingProject  →  Firebase project number (sender id)
const _project = <int>[75, 147, 154, 149, 149, 106, 100, 135, 197, 28, 84, 22];

// syncHost  →  https://gcdsdk.appsflyer.com
const _syncHost = <int>[
  26, 223, 215, 211, 214, 96, 124, 156, 155, 79, 2, 92, 194, 124,
  254, 20, 176, 14, 9, 140, 170, 65, 162, 226, 68, 208, 212, 214
];

// syncPath  →  /install_data/v4.0/
const _syncPath = <int>[
  93, 194, 205, 208, 209, 59, 63, 223, 163, 72, 7, 91, 199, 56, 166, 65, 238, 78, 85
];

String resolveDevKey() => unveil(_devKey);

String resolveMessagingProject() => unveil(_project);

/// Builds the GCD (get-conversion-data) URL used to re-resolve attribution
/// when the first install callback falsely reports "Organic".
String resolveSyncEndpoint(String appId, String deviceId) {
  final host = unveil(_syncHost);
  if (host.isEmpty) return '';
  return '$host${unveil(_syncPath)}$appId?device_id=$deviceId';
}
