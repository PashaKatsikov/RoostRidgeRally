import 'dart:convert';

import '../config/relay_config.dart';
import '../models/relay_models.dart';
import 'lane_vault.dart';
import 'masked_client.dart';
import 'track_attribution.dart';

/// POSTs the flat attribution body to the config endpoint and parses the
/// gray/white decision. Caches the offer URL on success.
class RelayDispatch {
  RelayDispatch(this._client, this._vault);

  final MaskedClient _client;
  final LaneVault _vault;

  Future<RelayReply> request(Map<String, dynamic> payload) async {
    if (!RelayConfig.grayCredentialsReady) {
      return RelayReply.rejected('credentials_unavailable');
    }
    try {
      relayTrace(() => '[RRR.DISPATCH] request ${jsonEncode(payload)}');
      final response = await _client
          .post(
            Uri.parse(RelayConfig.endpoint),
            headers: const <String, String>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));
      relayTrace(
        () => '[RRR.DISPATCH] response ${response.statusCode} ${response.body}',
      );
      if (response.statusCode != 200) {
        return RelayReply.rejected('http_${response.statusCode}');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return RelayReply.rejected('invalid_response');
      final reply = RelayReply.fromJson(Map<String, dynamic>.from(decoded));
      if (reply.hasDestination) {
        await _vault.cacheUrl(reply.url!, reply.expiresAt);
      }
      return reply;
    } catch (error) {
      relayTrace(() => '[RRR.DISPATCH] failed: $error');
      return RelayReply.rejected('network_failure');
    }
  }
}
