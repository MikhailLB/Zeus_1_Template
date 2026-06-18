import 'dart:convert';
import '../contracts/gateway_verdict.dart';
import '../env/app_facade.dart';
import 'device_agent.dart';
import 'vault.dart';

// ----------------------------------------------------------------------------
// VERDICT GATEWAY — talks to the config endpoint.
//
// Posts the assembled attribution payload and parses the ruling. A positive
// ruling (ok + url) is cached in the vault so a later launch can fall back to
// it when the network is flaky. A negative ruling is final for that install:
// the boot gate flips the route to native and never asks again.
// ----------------------------------------------------------------------------

class VerdictGateway {
  final Vault _vault;
  VerdictGateway(this._vault);

  Future<GatewayVerdict> consult(Map<String, dynamic> payload) async {
    final endpoint = AppFacade.gatewayUrl;
    if (endpoint.isEmpty) return GatewayVerdict.fault('endpoint unset');

    try {
      final response = await deviceAgent
          .post(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(AppFacade.gatewayTimeout);

      if (response.statusCode != 200) {
        return GatewayVerdict.fault('http ${response.statusCode}');
      }

      final verdict = GatewayVerdict.parse(
        jsonDecode(response.body) as Map<String, dynamic>,
      );

      if (verdict.hasDestination) {
        await _vault.writeDestination(verdict.destination!);
        final until = verdict.validUntil;
        if (until != null) await _vault.setExpiry(until);
      }

      return verdict;
    } catch (e) {
      return GatewayVerdict.fault(e.toString());
    }
  }

  Future<String?> cachedDestination() => _vault.readDestination();
}
