class NetworkChallenge {
  final String challengeId;
  final String challengePayload;
  final Uri localEndpoint;
  final DateTime expiresAt;

  const NetworkChallenge({required this.challengeId, required this.challengePayload, required this.localEndpoint, required this.expiresAt});

  factory NetworkChallenge.fromJson(Map<String, dynamic> json) => NetworkChallenge(
        challengeId: json['challenge_id'] as String,
        challengePayload: json['challenge_payload'] as String,
        localEndpoint: Uri.parse(json['local_endpoint'] as String),
        expiresAt: DateTime.parse(json['expires_at'] as String),
      );
}

class NetworkProof {
  final String value;
  final DateTime expiresAt;

  const NetworkProof({required this.value, required this.expiresAt});

  factory NetworkProof.fromJson(Map<String, dynamic> json) {
    final value = json['network_proof'] as String;
    if (value.length != 43) throw const NetworkException(NetworkError.invalidProof, 'Bukti jaringan tidak valid.');
    return NetworkProof(value: value, expiresAt: DateTime.parse(json['expires_at'] as String));
  }
}

enum NetworkError { verifierUnreachable, wrongSatker, internetUnavailable, invalidProof, server, timeout }

class NetworkException implements Exception {
  final NetworkError code;
  final String message;
  const NetworkException(this.code, this.message);
  @override String toString() => message;
}
