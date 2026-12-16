import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../../core/config/api_config.dart';
import '../../auth/data/auth_api.dart';
import 'network_models.dart';

class NetworkValidationApi {
  final http.Client client;
  final AuthApi auth;
  NetworkValidationApi({http.Client? client, AuthApi? auth}) : client = client ?? http.Client(), auth = auth ?? AuthApi();

  Future<NetworkProof> validate() async {
    NetworkChallenge? challenge;
    try {
      final raw = await auth.networkChallenge();
      challenge = NetworkChallenge.fromJson((raw['data'] as Map).cast<String, dynamic>());
      if (challenge.expiresAt.isBefore(DateTime.now().toUtc())) throw const NetworkException(NetworkError.timeout, 'Challenge jaringan sudah kedaluwarsa.');

      // Keep this payload untouched: the verifier contract signs the exact string.
      final response = await client.post(challenge.localEndpoint, headers: {'Content-Type': 'application/json', 'Accept': 'application/json'}, body: jsonEncode({'challenge_payload': challenge.challengePayload})).timeout(const Duration(seconds: 2));
      if (response.statusCode < 200 || response.statusCode >= 300) throw const NetworkException(NetworkError.verifierUnreachable, 'Verifier kantor tidak terjangkau.');
      final verifier = (jsonDecode(response.body) as Map).cast<String, dynamic>();
      final data = (verifier['data'] as Map? ?? verifier).cast<String, dynamic>();
      final signature = data['signature'] as String?;
      if (signature == null || signature.isEmpty) throw const NetworkException(NetworkError.verifierUnreachable, 'Respons verifier kantor tidak valid.');
      final verified = await auth.verifyNetworkChallenge(challenge.challengeId, signature);
      return NetworkProof.fromJson((verified['data'] as Map).cast<String, dynamic>());
    } on NetworkException {
      rethrow;
    } on AuthException catch (error) {
      if (error.statusCode == 403) {
        throw const NetworkException(NetworkError.wrongSatker, 'Perangkat terhubung ke Wi-Fi satker lain.');
      }
      rethrow;
    } on SocketException {
      throw const NetworkException(NetworkError.internetUnavailable, 'Koneksi internet bermasalah.');
    } on http.ClientException {
      throw const NetworkException(NetworkError.verifierUnreachable, 'Verifier kantor tidak terjangkau.');
    } on FormatException {
      throw const NetworkException(NetworkError.server, 'Respons jaringan tidak valid.');
    } on TimeoutException {
      throw const NetworkException(NetworkError.verifierUnreachable, 'Verifier kantor tidak terjangkau.');
    }
  }
}
