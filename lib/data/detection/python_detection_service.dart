import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_logger.dart';
import '../../features/scanner/models/scan_request.dart';
import '../rules/rule_engine.dart';
import 'python_detection_models.dart';

final Provider<PythonDetectionService> pythonDetectionServiceProvider =
    Provider<PythonDetectionService>((Ref ref) {
  return PythonDetectionService();
});

final FutureProvider<EngineHealth> pythonEngineHealthProvider =
    FutureProvider<EngineHealth>((Ref ref) async {
  return ref.watch(pythonDetectionServiceProvider).health();
});

/// Flutter client for the embedded Android Python engine MethodChannel
/// (`com.digitalkavach.app/python_engine`) implementing frozen Contract v1.0.0.
///
/// Guarantees:
/// - Preserves Python verdict, risk score, and confidence verbatim.
/// - Never maps exceptions, timeouts, or unavailable runtimes to `SAFE`.
class PythonDetectionService {
  PythonDetectionService({
    MethodChannel? channel,
    this.initTimeout = const Duration(seconds: 10),
    this.scanTimeout = const Duration(seconds: 5),
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.digitalkavach.app/python_engine';

  final MethodChannel _channel;
  final Duration initTimeout;
  final Duration scanTimeout;

  Future<EngineHealth> initialize() async {
    return _invokeHealth('initialize');
  }

  Future<EngineHealth> health() async {
    return _invokeHealth('health');
  }

  Future<EngineHealth> _invokeHealth(String method) async {
    try {
      final String? raw =
          await _channel.invokeMethod<String>(method).timeout(initTimeout);
      if (raw == null || raw.isEmpty) {
        return EngineHealth.unavailable('Empty response from Python bridge');
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return EngineHealth.unavailable('Malformed health JSON from Python bridge');
      }
      return EngineHealth.fromJson(decoded);
    } on MissingPluginException {
      return EngineHealth.unavailable('Embedded Python bridge unavailable on this platform');
    } on TimeoutException {
      return EngineHealth.unavailable('Python bridge timed out');
    } on PlatformException catch (e) {
      return EngineHealth.unavailable(e.message ?? 'Native Python bridge error');
    } on FormatException {
      return EngineHealth.unavailable('Invalid health JSON from Python bridge');
    } catch (e) {
      return EngineHealth.unavailable('Unexpected Python bridge error (${e.runtimeType})');
    }
  }

  Future<DetectionEnvelope> scan({
    required String value,
    String type = 'auto',
    String? sender,
    String? requestId,
  }) async {
    final String effectiveReqId =
        (requestId != null && requestId.trim().isNotEmpty)
            ? requestId.trim()
            : 'dk-${DateTime.now().microsecondsSinceEpoch}';

    final String requestJson = jsonEncode(<String, dynamic>{
      'schema_version': kPythonContractSchemaVersion,
      'request_id': effectiveReqId,
      'type': type,
      'value': value,
      if (sender != null && sender.trim().isNotEmpty) 'sender': sender.trim(),
    });

    try {
      final String? raw = await _channel
          .invokeMethod<String>(
            'scan',
            <String, dynamic>{'requestJson': requestJson},
          )
          .timeout(scanTimeout);

      if (raw == null || raw.isEmpty) {
        return DetectionEnvelope.failure(
          status: DetectionStatus.error,
          code: 'empty_response',
          message: 'Python engine returned an empty response',
          requestId: effectiveReqId,
        );
      }

      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return DetectionEnvelope.failure(
          status: DetectionStatus.error,
          code: 'invalid_json',
          message: 'Python engine returned non-object JSON',
          requestId: effectiveReqId,
        );
      }

      return DetectionEnvelope.fromJson(decoded);
    } on MissingPluginException {
      return DetectionEnvelope.failure(
        status: DetectionStatus.runtimeUnavailable,
        code: 'bridge_missing',
        message: 'Embedded Python bridge is not available on this platform',
        requestId: effectiveReqId,
        retryable: false,
      );
    } on TimeoutException {
      return DetectionEnvelope.failure(
        status: DetectionStatus.error,
        code: 'timeout',
        message: 'Python scan timed out after ${scanTimeout.inSeconds}s',
        requestId: effectiveReqId,
        retryable: true,
      );
    } on PlatformException catch (e) {
      AppLogger.w('PythonBridge PlatformException: ${e.code}', tag: 'python');
      return DetectionEnvelope.failure(
        status: DetectionStatus.error,
        code: e.code,
        message: e.message ?? 'Native Python bridge error',
        requestId: effectiveReqId,
        retryable: true,
      );
    } on FormatException {
      return DetectionEnvelope.failure(
        status: DetectionStatus.error,
        code: 'invalid_json',
        message: 'Malformed JSON received from Python engine',
        requestId: effectiveReqId,
      );
    } catch (e) {
      return DetectionEnvelope.failure(
        status: DetectionStatus.error,
        code: 'unexpected_error',
        message: 'Python scan failed (${e.runtimeType})',
        requestId: effectiveReqId,
      );
    }
  }

  /// Convenience helper mapping a [ScanRequest] (preserving raw `upi://` QR URIs).
  Future<DetectionEnvelope> scanRequest(ScanRequest req) {
    final String type = req.source == ScanSource.qr ? 'qr' : 'auto';
    final String value =
        (req.source == ScanSource.qr &&
                req.rawPayload != null &&
                req.rawPayload!.trim().isNotEmpty)
            ? req.rawPayload!.trim()
            : req.text;
    return scan(value: value, type: type, sender: req.senderTitle);
  }

  Future<void> shutdown() async {
    try {
      await _channel.invokeMethod<String>('shutdown').timeout(scanTimeout);
    } catch (_) {
      // Best-effort teardown.
    }
  }
}
