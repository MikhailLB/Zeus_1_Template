import 'dart:convert';
import 'dart:typed_data';

// ----------------------------------------------------------------------------
// VEIL — byte-blob deobfuscator for sensitive runtime strings.
//
// Every secret that must not appear as a plain literal in the APK (gateway
// host, attribution dev key, messaging project number, GCD host, user-agent
// version fragments) is shipped as an obfuscated byte blob and reconstructed
// here at runtime.
//
// The mask is derived from a project-local seed phrase. The transform mixes a
// rolling FNV-style fold with an xorshift32 stream, then folds in the byte
// index so repeated plaintext bytes never map to the same output byte. The
// operation is its own inverse, so the encoder in tool/seal_secrets.dart and
// this decoder share the exact same maths.
//
// To rotate the binary fingerprint: change `_seedPhrase`, then re-run
// `dart run tool/seal_secrets.dart` and paste the fresh blobs back into the
// env/ files. Never reuse a seed across two shipped projects.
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

final Uint8List _mask = _forgeMask();

/// Reconstructs the original UTF-8 string from an obfuscated byte blob.
/// Returns an empty string for an empty blob.
String unveil(List<int> blob) {
  if (blob.isEmpty) return '';
  final raw = Uint8List(blob.length);
  for (var i = 0; i < blob.length; i++) {
    raw[i] = (blob[i] ^ _mask[i % _maskWidth] ^ (i & 0x1F)) & 0xFF;
  }
  return utf8.decode(raw, allowMalformed: true);
}
