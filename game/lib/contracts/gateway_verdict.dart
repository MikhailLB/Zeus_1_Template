/// Decoded answer from the config gateway.
///
/// Wire shape: `{ "ok": bool, "url": string?, "message": string?, "expires": int? }`
class GatewayVerdict {
  final bool allowed;
  final String? destination;
  final String? note;
  final int? validUntil;

  const GatewayVerdict({
    required this.allowed,
    this.destination,
    this.note,
    this.validUntil,
  });

  bool get hasDestination =>
      allowed && destination != null && destination!.isNotEmpty;

  factory GatewayVerdict.parse(Map<String, dynamic> json) {
    return GatewayVerdict(
      allowed: json['ok'] == true,
      destination: json['url'] as String?,
      note: json['message'] as String?,
      validUntil: (json['expires'] as num?)?.toInt(),
    );
  }

  factory GatewayVerdict.fault(String note) =>
      GatewayVerdict(allowed: false, note: note);
}
