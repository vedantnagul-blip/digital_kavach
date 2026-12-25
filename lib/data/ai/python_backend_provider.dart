import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/errors/kavach_exception.dart';
import '../../core/utils/app_logger.dart';
import '../../data/rules/rule_engine.dart';
import '../../data/rules/score_aggregator.dart';
import '../../features/scanner/models/scan_request.dart';
import '../../features/scanner/models/verdict.dart';
import 'ai_provider.dart';
import 'python_engine_config.dart';

final Provider<PythonBackendProvider?> pythonBackendProvider =
    Provider<PythonBackendProvider?>((Ref ref) {
  final PythonEngineConfig config = ref.watch(pythonEngineConfigProvider);
  if (!config.isConfigured) {
    return null;
  }
  final PythonBackendProvider provider = PythonBackendProvider(
    baseUrl: config.normalizedBaseUrl,
    apiKey: config.apiKey.isEmpty ? null : config.apiKey,
  );
  ref.onDispose(provider.close);
  return provider;
});

/// Client for the Digital Kavach Python FastAPI engine (`POST /v1/scan`).
///
/// Maps Python's `RiskResult.as_dict()` JSON into Digital Kavach's [Verdict].
class PythonBackendProvider implements AiProviderClient {
  PythonBackendProvider({
    required String baseUrl,
    this.apiKey,
    this.timeout = const Duration(seconds: 6),
    http.Client? client,
  })  : baseUrl = _normalizeBaseUrl(baseUrl),
        _client = client ?? http.Client(),
        _ownsClient = client == null;

  final String baseUrl;
  final String? apiKey;
  final Duration timeout;
  final http.Client _client;
  final bool _ownsClient;

  @override
  final String name = 'python_engine';

  @override
  final bool supportsVision = false;

  static String _normalizeBaseUrl(String raw) {
    String trimmed = raw.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Releases the underlying HTTP client if owned by this provider.
  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }

  String _mapInputType(ScanSource source) {
    switch (source) {
      case ScanSource.qr:
        return 'qr';
      case ScanSource.notification:
      case ScanSource.shareText:
      case ScanSource.shareImage:
      case ScanSource.paste:
        return 'auto';
    }
  }

  /// Parses the Python `RiskResult.as_dict()` JSON payload into a [Verdict].
  static Verdict parseResponse(Map<String, dynamic> data) {
    final String rawVerdict = (data['verdict'] as String?) ?? 'UNVERIFIED';
    final VerdictLevel level = VerdictLevelX.fromWire(rawVerdict);

    final double rawScore = (data['risk_score'] as num?)?.toDouble() ?? 0.0;
    final int riskScore = rawScore.round().clamp(0, 100);

    final double rawConfidence = (data['confidence'] as num?)?.toDouble() ?? 0.5;
    final double confidence = rawConfidence.clamp(0.0, 1.0);

    final List<dynamic> indicatorsRaw =
        (data['matched_indicators'] as List<dynamic>?) ?? const <dynamic>[];
    final List<Map<String, dynamic>> positiveIndicators = indicatorsRaw
        .whereType<Map<String, dynamic>>()
        .where((Map<String, dynamic> item) =>
            ((item['weight'] as num?)?.toDouble() ?? 0.0) > 0.0)
        .toList(growable: false);

    final String patternMatched = positiveIndicators.isNotEmpty
        ? ((positiveIndicators.first['group'] as String?)?.trim().isNotEmpty == true
            ? (positiveIndicators.first['group'] as String).trim()
            : ((positiveIndicators.first['id'] as String?) ?? 'pattern_match'))
        : ((data['input_type'] as String?) ?? 'none');

    final List<String> redFlags = positiveIndicators
        .map((Map<String, dynamic> item) {
          final String desc = (item['description'] as String?)?.trim() ?? '';
          if (desc.isNotEmpty) return desc;
          return (item['id'] as String?)?.trim() ?? '';
        })
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);

    final String explanation = (data['explanation'] as String?)?.trim() ?? '';
    final String action = (data['recommended_action'] as String?)?.trim() ?? '';
    final String? modelVersion = (data['model_version'] as String?)?.trim();

    return Verdict(
      verdict: level,
      riskScore: riskScore,
      patternMatched: patternMatched,
      confidence: confidence,
      redFlags: redFlags,
      explanationNative: explanation,
      recommendedActions: action.isNotEmpty ? <String>[action] : const <String>[],
      provider: AiProviderInfo(
        provider: AiProvider.pythonEngine,
        model: (modelVersion != null && modelVersion.isNotEmpty && modelVersion != 'none')
            ? modelVersion
            : 'RiskEngine',
      ),
    );
  }

  /// Checks `GET /health` to verify the FastAPI server is reachable.
  Future<bool> healthCheck() async {
    try {
      final Uri uri = Uri.parse('$baseUrl/health');
      final http.Response res = await _client.get(uri).timeout(timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Verdict> analyze(ScanRequest req) {
    return runCatching(() async {
      if (baseUrl.isEmpty) {
        throw const NoProviderException('Python engine URL is not configured');
      }

      // Send raw QR URI when available so Python's `analyse_upi_uri()` runs.
      final String payloadValue =
          (req.source == ScanSource.qr &&
                  req.rawPayload != null &&
                  req.rawPayload!.trim().isNotEmpty)
              ? req.rawPayload!.trim()
              : req.text;

      final Uri uri = Uri.parse('$baseUrl/v1/scan');
      final Map<String, String> headers = <String, String>{
        'Content-Type': 'application/json',
        if (apiKey != null && apiKey!.trim().isNotEmpty)
          'x-api-key': apiKey!.trim(),
      };

      final http.Response res = await _client
          .post(
            uri,
            headers: headers,
            body: jsonEncode(<String, dynamic>{
              'value': payloadValue,
              'type': _mapInputType(req.source),
              if (req.senderTitle != null && req.senderTitle!.trim().isNotEmpty)
                'sender': req.senderTitle!.trim(),
            }),
          )
          .timeout(timeout);

      if (res.statusCode != 200) {
        throw AiProviderException(name, 'HTTP ${res.statusCode}');
      }

      final Object? decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const AiParseException('Python API returned non-object JSON');
      }

      final Verdict verdict = parseResponse(decoded);
      AppLogger.i(
        'PythonEngine verdict=${verdict.verdict.wire} '
        'score=${verdict.riskScore} model=${verdict.provider.model}',
        tag: 'ai',
      );
      return verdict;
    });
  }
}
