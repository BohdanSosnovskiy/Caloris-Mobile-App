import 'dart:convert';
import 'package:http/http.dart' as http;
import '../local/app_database.dart';

class SyncResult {
  final int pushedCount;
  final int pulledCount;
  final int serverTime;

  const SyncResult({
    required this.pushedCount,
    required this.pulledCount,
    required this.serverTime,
  });
}

class SyncService {
  final AppDatabase database;
  final http.Client httpClient;

  SyncService({
    required this.database,
    http.Client? httpClient,
  }) : httpClient = httpClient ?? http.Client();

  Future<String> getServerUrl() async =>
      (await database.getMeta('server_url')) ?? '';

  Future<String> getApiToken() async =>
      (await database.getMeta('api_token')) ?? '';

  Future<void> saveConnectionSettings({
    required String serverUrl,
    required String apiToken,
  }) async {
    final trimmed = serverUrl.trim().replaceAll(RegExp(r'/+$'), '');
    await database.setMeta('server_url', trimmed);
    await database.setMeta('api_token', apiToken.trim());
  }

  Map<String, String> _headers(String token) => {
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  /// Performs two-phase offline-first synchronization:
  /// 1) Push all local `pending` records (LWW on `updated_at`)
  /// 2) Pull delta records modified since `last_pull_timestamp` (`server_updated_at`)
  Future<SyncResult> syncNow() async {
    final baseUrl = await getServerUrl();
    if (baseUrl.isEmpty) {
      throw Exception('Server URL is empty');
    }
    final token = await getApiToken();

    // 1. PUSH
    final pendingPayload = await database.collectPendingPayload();
    int pushedCount = 0;
    pendingPayload.forEach((_, rows) => pushedCount += rows.length);

    if (pushedCount > 0) {
      final pushRes = await httpClient
          .post(
            Uri.parse('$baseUrl/api/sync/push'),
            headers: _headers(token),
            body: jsonEncode({
              'deviceId': database.deviceId,
              'changes': pendingPayload,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (pushRes.statusCode < 200 || pushRes.statusCode >= 300) {
        throw Exception('Push failed (${pushRes.statusCode}): ${pushRes.body}');
      }

      final pushBody = jsonDecode(pushRes.body) as Map<String, dynamic>;
      final rawAccepted =
          (pushBody['acceptedIds'] as Map<String, dynamic>?) ?? {};
      final acceptedIds = rawAccepted.map(
        (k, v) => MapEntry(
          k,
          (v as List<dynamic>).map((e) => e.toString()).toList(),
        ),
      );
      await database.markAllSynced(acceptedIds);
    }

    // 2. PULL
    final sinceStr = (await database.getMeta('last_pull_timestamp')) ?? '0';
    final pullRes = await httpClient
        .get(
          Uri.parse('$baseUrl/api/sync/pull?since=$sinceStr'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 15));

    if (pullRes.statusCode < 200 || pullRes.statusCode >= 300) {
      throw Exception('Pull failed (${pullRes.statusCode}): ${pullRes.body}');
    }

    final pullBody = jsonDecode(pullRes.body) as Map<String, dynamic>;
    final serverTime = (pullBody['serverTime'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final rawChanges = (pullBody['changes'] as Map<String, dynamic>?) ?? {};

    int pulledCount = 0;
    final typedChanges = <String, List<Map<String, dynamic>>>{};
    rawChanges.forEach((table, list) {
      final rows = (list as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      pulledCount += rows.length;
      typedChanges[table] = rows;
    });

    if (pulledCount > 0) {
      await database.applyRemoteChanges(typedChanges);
    }
    await database.setMeta('last_pull_timestamp', serverTime.toString());

    return SyncResult(
      pushedCount: pushedCount,
      pulledCount: pulledCount,
      serverTime: serverTime,
    );
  }

  /// Optional bridge: asks the connected backend / local LLM (Ollama / OpenAI-compatible)
  /// to estimate per-100g macros, salt & sugar from a natural language dish description.
  Future<Map<String, dynamic>> estimateDishViaLocalAi({
    required String description,
    required String locale,
  }) async {
    final baseUrl = await getServerUrl();
    if (baseUrl.isEmpty) {
      throw Exception('Connect server URL in Sync settings to use Local AI');
    }
    final token = await getApiToken();
    final res = await httpClient
        .post(
          Uri.parse('$baseUrl/api/ai/estimate-food'),
          headers: _headers(token),
          body: jsonEncode({
            'description': description,
            'locale': locale,
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('AI estimate failed (${res.statusCode}): ${res.body}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
