import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';

// ----------------------------------------------------------------------------
// LINK PROBE — connectivity check with a real reachability test.
//
// A radio being "connected" does not guarantee the internet works, so a
// positive radio state is confirmed with a short DNS lookup before the gray
// flow trusts the link.
// ----------------------------------------------------------------------------

class LinkProbe {
  final Connectivity _conn = Connectivity();

  Stream<List<ConnectivityResult>> get changes => _conn.onConnectivityChanged;

  Future<bool> online() async {
    final states = await _conn.checkConnectivity();
    final hasRadio = states.any((s) => s != ConnectivityResult.none);
    if (!hasRadio) return false;

    try {
      final hosts = await InternetAddress.lookup('cloudflare.com')
          .timeout(const Duration(seconds: 3));
      return hosts.isNotEmpty && hosts.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
