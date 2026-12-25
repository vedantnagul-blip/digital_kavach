import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:digital_kavach/data/detection/python_detection_models.dart';
import 'package:digital_kavach/data/detection/python_detection_service.dart';
import 'package:digital_kavach/data/rules/rule_engine.dart';
import 'package:digital_kavach/data/rules/score_aggregator.dart';
import 'package:digital_kavach/features/scanner/models/scan_request.dart';
import 'package:digital_kavach/features/scanner/models/verdict.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel(PythonDetectionService.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('health parses ready rules-only payload accurately', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      expect(call.method, 'health');
      return jsonEncode(<String, dynamic>{
        'schema_version': '1.0.0',
        'status': 'ready',
        'runtime': <String, dynamic>{
          'engine_initialized': true,
          'android_runtime_verified': false,
          'python_version': '3.11.2',
        },
        'knowledge_base': <String, dynamic>{'ok': true},
        'models': <String, dynamic>{
          'ml_inference_enabled': false,
          'rules_only_mode': true,
        },
        'database': <String, dynamic>{'present': false, 'populated': false},
      });
    });

    final PythonDetectionService svc = PythonDetectionService(channel: channel);
    final EngineHealth h = await svc.health();
    expect(h.isReady, isTrue);
    expect(h.knowledgeBaseOk, isTrue);
    expect(h.mlInferenceEnabled, isFalse);
    expect(h.rulesOnlyMode, isTrue);
    expect(h.databasePresent, isFalse);
    expect(h.androidRuntimeVerified, isFalse);
  });

  test('scan preserves SCAM verdict and score verbatim', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      expect(call.method, 'scan');
      final Map<dynamic, dynamic> args = call.arguments as Map<dynamic, dynamic>;
      final Map<String, dynamic> req =
          jsonDecode(args['requestJson'] as String) as Map<String, dynamic>;
      expect(req['schema_version'], '1.0.0');
      expect(req['type'], 'qr');
      expect(req['value'], startsWith('upi://pay?'));

      return jsonEncode(<String, dynamic>{
        'schema_version': '1.0.0',
        'request_id': req['request_id'],
        'status': 'ok',
        'duration_ms': 6.4,
        'result': <String, dynamic>{
          'verdict': 'SCAM',
          'risk_score': 91.5,
          'confidence': 0.88,
          'matched_indicators': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'IMP-1',
              'group': 'kyc_scam',
              'description': 'Urgent KYC suspension threat',
              'weight': 40.0,
            },
            <String, dynamic>{
              'id': 'GUARD-1',
              'group': 'guard',
              'description': 'Negation guard (ignored in redFlags)',
              'weight': -20.0,
            },
          ],
          'explanation': 'Urgent KYC phishing indicator detected.',
          'evidence_sources': <String>['rule_engine'],
          'recommended_action': 'Do not share OTP or pay.',
          'dimensions': <String, double>{'message': 91.5},
          'sender_authenticity': 'unknown',
          'input_type': 'qr',
          'model_version': 'none',
          'timestamp': '2026-12-25T00:00:00Z',
        },
        'error': null,
      });
    });

    final PythonDetectionService svc = PythonDetectionService(channel: channel);
    final DetectionEnvelope env = await svc.scanRequest(const ScanRequest(
      text: 'Scan QR',
      source: ScanSource.qr,
      rawPayload: 'upi://pay?pa=fraud@ybl&pn=Bank',
    ));

    expect(env.isOk, isTrue);
    final Verdict v = env.result!.toVerdict();
    expect(v.verdict, VerdictLevel.red);
    expect(v.riskScore, 92);
    expect(v.confidence, 0.88);
    expect(v.redFlags, <String>['Urgent KYC suspension threat']);
    expect(v.provider.provider, AiProvider.pythonEngine);
  });

  test('UNVERIFIED verdict maps to amber, never SAFE/green', () async {
    final DetectionEnvelope env = DetectionEnvelope.fromJson(<String, dynamic>{
      'schema_version': '1.0.0',
      'request_id': 'req-unv',
      'status': 'ok',
      'duration_ms': 1.2,
      'result': <String, dynamic>{
        'verdict': 'UNVERIFIED',
        'risk_score': 17.1,
        'confidence': 0.25,
        'matched_indicators': <dynamic>[],
        'explanation': 'Could not verify unknown URL.',
        'evidence_sources': <String>[],
        'recommended_action': 'Verify independently.',
        'dimensions': <String, double>{},
        'sender_authenticity': 'unknown',
        'input_type': 'url',
        'model_version': 'none',
        'timestamp': '2026-12-25T00:00:00Z',
      },
    });

    final Verdict v = env.result!.toVerdict();
    expect(v.verdict, VerdictLevel.amber);
  });

  test('MissingPluginException returns runtimeUnavailable, never SAFE', () async {
    final PythonDetectionService svc = PythonDetectionService(channel: channel);
    final DetectionEnvelope env = await svc.scan(value: 'http://example.com');
    expect(env.isOk, isFalse);
    expect(env.status, DetectionStatus.runtimeUnavailable);
    expect(env.result, isNull);
  });

  test('incompatible schema major version returns error', () {
    final DetectionEnvelope env = DetectionEnvelope.fromJson(<String, dynamic>{
      'schema_version': '2.0.0',
      'request_id': 'req-v2',
      'status': 'ok',
    });
    expect(env.status, DetectionStatus.error);
    expect(env.error?.code, 'incompatible_schema');
  });
}
