import 'package:flutter/foundation.dart';

import '../../data/rules/score_aggregator.dart';
import '../../features/scanner/models/verdict.dart';

/// Frozen Contract v1.0.0 (`docs/architecture/python_flutter_contract.md`).
const String kPythonContractSchemaVersion = '1.0.0';

enum DetectionStatus { ok, incomplete, runtimeUnavailable, error }

extension DetectionStatusX on DetectionStatus {
  static DetectionStatus fromWire(String? raw) {
    switch (raw) {
      case 'ok':
        return DetectionStatus.ok;
      case 'incomplete':
        return DetectionStatus.incomplete;
      case 'runtime_unavailable':
        return DetectionStatus.runtimeUnavailable;
      case 'error':
      default:
        return DetectionStatus.error;
    }
  }

  String get wire {
    switch (this) {
      case DetectionStatus.ok:
        return 'ok';
      case DetectionStatus.incomplete:
        return 'incomplete';
      case DetectionStatus.runtimeUnavailable:
        return 'runtime_unavailable';
      case DetectionStatus.error:
        return 'error';
    }
  }
}

@immutable
class DetectionError {
  const DetectionError({
    required this.code,
    required this.message,
    this.retryable = false,
  });

  final String code;
  final String message;
  final bool retryable;

  factory DetectionError.fromJson(Map<String, dynamic> j) => DetectionError(
        code: (j['code'] as String?) ?? 'unknown_error',
        message: (j['message'] as String?) ?? 'Detection failed',
        retryable: (j['retryable'] as bool?) ?? false,
      );
}

@immutable
class RiskResultData {
  const RiskResultData({
    required this.rawVerdict,
    required this.riskScore,
    required this.confidence,
    required this.matchedIndicators,
    required this.explanation,
    required this.evidenceSources,
    required this.recommendedAction,
    required this.dimensions,
    required this.senderAuthenticity,
    required this.inputType,
    required this.modelVersion,
    required this.timestamp,
  });

  /// Authoritative Python verdict string (`SAFE` | `SUSPICIOUS` | `SCAM` | `UNVERIFIED`).
  final String rawVerdict;
  final double riskScore;
  final double confidence;
  final List<Map<String, dynamic>> matchedIndicators;
  final String explanation;
  final List<String> evidenceSources;
  final String recommendedAction;
  final Map<String, double> dimensions;
  final String senderAuthenticity;
  final String inputType;
  final String modelVersion;
  final String timestamp;

  bool get isUnverified => rawVerdict.toUpperCase() == 'UNVERIFIED';

  /// Converts verbatim to Flutter's [Verdict] without modifying risk score,
  /// verdict semantics, or confidence. Unknown / `UNVERIFIED` always maps to
  /// [VerdictLevel.amber] (never `green`/`SAFE`).
  Verdict toVerdict() {
    final List<String> flags = matchedIndicators
        .where((Map<String, dynamic> m) =>
            ((m['weight'] as num?)?.toDouble() ?? 0.0) > 0.0)
        .map((Map<String, dynamic> m) {
          final String desc = (m['description'] as String?)?.trim() ?? '';
          if (desc.isNotEmpty) return desc;
          return (m['id'] as String?)?.trim() ?? '';
        })
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);

    final String pattern = matchedIndicators.isNotEmpty
        ? ((matchedIndicators.first['group'] as String?)?.trim().isNotEmpty == true
            ? (matchedIndicators.first['group'] as String).trim()
            : ((matchedIndicators.first['id'] as String?) ?? inputType))
        : inputType;

    return Verdict(
      verdict: VerdictLevelX.fromWire(rawVerdict),
      riskScore: riskScore.round().clamp(0, 100),
      patternMatched: pattern,
      confidence: confidence.clamp(0.0, 1.0),
      redFlags: flags,
      explanationNative: explanation,
      recommendedActions:
          recommendedAction.isNotEmpty ? <String>[recommendedAction] : const <String>[],
      provider: AiProviderInfo(
        provider: AiProvider.pythonEngine,
        model: (modelVersion.isNotEmpty && modelVersion != 'none')
            ? modelVersion
            : 'RiskEngine (rules)',
      ),
    );
  }

  factory RiskResultData.fromJson(Map<String, dynamic> j) {
    final List<dynamic> rawIndicators =
        (j['matched_indicators'] as List<dynamic>?) ?? const <dynamic>[];
    final Map<String, dynamic> rawDims =
        (j['dimensions'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

    return RiskResultData(
      rawVerdict: (j['verdict'] as String?) ?? 'UNVERIFIED',
      riskScore: (j['risk_score'] as num?)?.toDouble() ?? 0.0,
      confidence: (j['confidence'] as num?)?.toDouble() ?? 0.0,
      matchedIndicators: rawIndicators
          .whereType<Map<String, dynamic>>()
          .toList(growable: false),
      explanation: (j['explanation'] as String?) ?? '',
      evidenceSources: ((j['evidence_sources'] as List<dynamic>?) ?? const <dynamic>[])
          .map((dynamic e) => e.toString())
          .toList(growable: false),
      recommendedAction: (j['recommended_action'] as String?) ?? '',
      dimensions: rawDims.map(
        (String k, dynamic v) =>
            MapEntry<String, double>(k, (v as num?)?.toDouble() ?? 0.0),
      ),
      senderAuthenticity: (j['sender_authenticity'] as String?) ?? 'unknown',
      inputType: (j['input_type'] as String?) ?? 'auto',
      modelVersion: (j['model_version'] as String?) ?? 'none',
      timestamp: (j['timestamp'] as String?) ?? '',
    );
  }
}

@immutable
class DetectionEnvelope {
  const DetectionEnvelope({
    required this.schemaVersion,
    required this.requestId,
    required this.status,
    required this.durationMs,
    this.result,
    this.error,
  });

  final String schemaVersion;
  final String requestId;
  final DetectionStatus status;
  final RiskResultData? result;
  final DetectionError? error;
  final double durationMs;

  bool get isOk => status == DetectionStatus.ok && result != null;
  bool get isRuntimeUnavailable => status == DetectionStatus.runtimeUnavailable;

  factory DetectionEnvelope.failure({
    required DetectionStatus status,
    required String code,
    required String message,
    String requestId = '',
    bool retryable = false,
  }) =>
      DetectionEnvelope(
        schemaVersion: kPythonContractSchemaVersion,
        requestId: requestId,
        status: status,
        durationMs: 0.0,
        error: DetectionError(code: code, message: message, retryable: retryable),
      );

  factory DetectionEnvelope.fromJson(Map<String, dynamic> j) {
    final String version = (j['schema_version'] as String?) ?? '';
    final String expectedMajor = kPythonContractSchemaVersion.split('.').first;
    if (version.isEmpty || version.split('.').first != expectedMajor) {
      return DetectionEnvelope.failure(
        status: DetectionStatus.error,
        code: 'incompatible_schema',
        message: 'Incompatible schema_version "$version" (expected major $expectedMajor)',
        requestId: (j['request_id'] as String?) ?? '',
      );
    }

    final DetectionStatus status = DetectionStatusX.fromWire(j['status'] as String?);
    final Map<String, dynamic>? resultMap = j['result'] as Map<String, dynamic>?;
    final Map<String, dynamic>? errorMap = j['error'] as Map<String, dynamic>?;

    return DetectionEnvelope(
      schemaVersion: version,
      requestId: (j['request_id'] as String?) ?? '',
      status: status,
      result: resultMap != null ? RiskResultData.fromJson(resultMap) : null,
      error: errorMap != null ? DetectionError.fromJson(errorMap) : null,
      durationMs: (j['duration_ms'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

@immutable
class EngineHealth {
  const EngineHealth({
    required this.schemaVersion,
    required this.status,
    required this.engineInitialized,
    required this.androidRuntimeVerified,
    required this.knowledgeBaseOk,
    required this.mlInferenceEnabled,
    required this.rulesOnlyMode,
    required this.databasePresent,
    required this.databasePopulated,
    this.pythonVersion,
    this.initError,
  });

  final String schemaVersion;
  final String status; // ready | degraded | unavailable
  final bool engineInitialized;
  final bool androidRuntimeVerified;
  final bool knowledgeBaseOk;
  final bool mlInferenceEnabled;
  final bool rulesOnlyMode;
  final bool databasePresent;
  final bool databasePopulated;
  final String? pythonVersion;
  final String? initError;

  bool get isReady => status == 'ready' && engineInitialized;

  factory EngineHealth.unavailable(String reason) => EngineHealth(
        schemaVersion: kPythonContractSchemaVersion,
        status: 'unavailable',
        engineInitialized: false,
        androidRuntimeVerified: false,
        knowledgeBaseOk: false,
        mlInferenceEnabled: false,
        rulesOnlyMode: true,
        databasePresent: false,
        databasePopulated: false,
        initError: reason,
      );

  factory EngineHealth.fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> runtime =
        (j['runtime'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final Map<String, dynamic> kb =
        (j['knowledge_base'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final Map<String, dynamic> models =
        (j['models'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final Map<String, dynamic> db =
        (j['database'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

    return EngineHealth(
      schemaVersion: (j['schema_version'] as String?) ?? kPythonContractSchemaVersion,
      status: (j['status'] as String?) ?? 'unavailable',
      engineInitialized: (runtime['engine_initialized'] as bool?) ?? false,
      androidRuntimeVerified: (runtime['android_runtime_verified'] as bool?) ?? false,
      knowledgeBaseOk: (kb['ok'] as bool?) ?? false,
      mlInferenceEnabled: (models['ml_inference_enabled'] as bool?) ?? false,
      rulesOnlyMode: (models['rules_only_mode'] as bool?) ?? true,
      databasePresent: (db['present'] as bool?) ?? false,
      databasePopulated: (db['populated'] as bool?) ?? false,
      pythonVersion: runtime['python_version'] as String?,
      initError: j['init_error'] as String?,
    );
  }
}
