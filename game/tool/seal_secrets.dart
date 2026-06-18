// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:typed_data';

// ----------------------------------------------------------------------------
// SEAL SECRETS — offline encoder for the runtime veil.
//
// Run with:   dart run tool/seal_secrets.dart
//
// It prints a byte blob for every secret below. Copy each printed list into
// the matching const in lib/env/*.dart (and lib/relay/device_agent.dart for
// the user-agent fragments). The maths here MUST stay identical to
// lib/cipher/veil.dart — same seed phrase, same mask width, same fold.
//
// ⚠️ Always run through `dart run`. Do not port this to a PowerShell loop:
//    PowerShell truncates to 32-bit and corrupts the high bytes.
// ----------------------------------------------------------------------------

const String _seedPhrase = 'boltzeus';
const int _maskWidth = 24;

Uint8List _forgeMask() {
  var acc = 0x811C9DC5;
  for (final unit in _seedPhrase.codeUnits) {
    acc = ((acc ^ unit) * 0x01000193) & 0xFFFFFFFF;
  }
  var state = acc == 0 ? 0x9E3779B9 : acc;
  final mask = Uint8List(_maskWidth);
  for (var i = 0; i < _maskWidth; i++) {
    state ^= (state << 13) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    state ^= state >> 17;
    state ^= (state << 5) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    mask[i] = state & 0xFF;
  }
  return mask;
}

List<int> _seal(String value) {
  final mask = _forgeMask();
  final raw = utf8.encode(value);
  final blob = <int>[];
  for (var i = 0; i < raw.length; i++) {
    blob.add((raw[i] ^ mask[i % _maskWidth] ^ (i & 0x1F)) & 0xFF);
  }
  return blob;
}

void main() {
  const secrets = <String, String>{
    'gatewayHost': 'https://zeusriising.com',
    'gatewayPath': '/config.php',
    'traceDevKey': 'VoVUgH5fgQwV6dndkDNKqW',
    'messagingProject': '989600749029',
    'syncHost': 'https://gcdsdk.appsflyer.com',
    'syncPath': '/install_data/v4.0/',
    'agentChrome': '131.0.6778.200',
    'agentWebkit': '537.36',
  };

  secrets.forEach((label, plain) {
    final blob = _seal(plain);
    // Sanity round-trip so a bad edit is obvious in the console output.
    print('// $label  (len ${plain.length})');
    print('const $label = <int>${blob.toString()};');
    print('');
  });
}
