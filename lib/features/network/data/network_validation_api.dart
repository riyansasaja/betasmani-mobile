import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../auth/data/auth_api.dart';
import '../../auth/data/auth_models.dart';
import 'network_models.dart';

class NetworkValidationApi {
  final http.Client client;
  final AuthApi auth;
  NetworkValidationApi({http.Client? client, AuthApi? auth}) : client = client ?? http.Client(), auth = auth ?? AuthApi();

  Future<NetworkProof> validate() async {
    NetworkChallenge? challenge;
    try {
      debugPrint('[network] requesting challenge from cloud');
      final raw = await auth.networkChallenge();
      challenge = NetworkChallenge.fromJson((raw['data'] as Map).cast<String, dynamic>());
      debugPrint(
        '[network] challenge received: host=${challenge.localEndpoint.host}, '
        'port=${challenge.localEndpoint.port}, path=${challenge.localEndpoint.path}',
      );
      if (challenge.expiresAt.isBefore(DateTime.now().toUtc())) throw const NetworkException(NetworkError.timeout, 'Challenge jaringan sudah kedaluwarsa.');

      // Keep this payload untouched: the verifier contract signs the exact string.
      debugPrint('[network] calling local verifier');
      // Allow extra time while the verifier is running in the development
      // Docker environment. Production should bring this back below 5 seconds
      // after the verifier performance issue is fixed.
      final response = await client.post(challenge.localEndpoint, headers: {'Content-Type': 'application/json', 'Accept': 'application/json'}, body: jsonEncode({'challenge_payload': challenge.challengePayload})).timeout(const Duration(seconds: 15));
      debugPrint('[network] local verifier response: status=${response.statusCode}');
      if (response.statusCode < 200 || response.statusCode >= 300) throw const NetworkException(NetworkError.verifierUnreachable, 'Verifier kantor tidak terjangkau.');
      final verifier = (jsonDecode(response.body) as Map).cast<String, dynamic>();
      final data = (verifier['data'] as Map? ?? verifier).cast<String, dynamic>();
      final signature = data['signature'] as String?;
      if (signature == null || signature.isEmpty) throw const NetworkException(NetworkError.verifierUnreachable, 'Respons verifier kantor tidak valid.');
      debugPrint('[network] local verifier returned a signature; sending it to cloud');
      final verified = await auth.verifyNetworkChallenge(challenge.challengeId, signature);
      debugPrint('[network] cloud accepted network proof');
      return NetworkProof.fromJson((verified['data'] as Map).cast<String, dynamic>());
    } on NetworkException catch (error) {
      debugPrint('[network] NetworkException: code=${error.code}');
      rethrow;
    } on AuthException catch (error) {
      debugPrint('[network] AuthException: status=${error.statusCode}');
      if (error.statusCode == 403) {
        throw const NetworkException(NetworkError.wrongSatker, 'Perangkat terhubung ke Wi-Fi satker lain.');
      }
      rethrow;
    } on SocketException catch (error) {
      debugPrint('[network] SocketException: $error');
      throw const NetworkException(NetworkError.internetUnavailable, 'Koneksi internet bermasalah.');
    } on http.ClientException catch (error) {
      debugPrint('[network] ClientException: $error');
      throw const NetworkException(NetworkError.verifierUnreachable, 'Verifier kantor tidak terjangkau.');
    } on FormatException catch (error) {
      debugPrint('[network] FormatException: $error');
      throw const NetworkException(NetworkError.server, 'Respons jaringan tidak valid.');
    } on TimeoutException catch (error) {
      debugPrint('[network] TimeoutException: $error');
      throw const NetworkException(NetworkError.verifierUnreachable, 'Verifier kantor tidak terjangkau.');
    }
  }
}
