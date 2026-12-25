import 'dart:convert';

import 'package:digital_kavach/core/errors/kavach_exception.dart';
import 'package:digital_kavach/data/ai/python_backend_provider.dart';
import 'package:digital_kavach/data/ai/python_engine_config.dart';
import 'package:digital_kavach/data/rules/rule_engine.dart';
import 'package:digital_kavach/data/rules/score_aggregator.dart';
import 'package:digital_kavach/features/scanner/models/scan_request.dart';
import 'package:digital_kavach/features/scanner/models/verdict.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('VerdictLevelX.fromWire', () {
    test('maps known verdicts and fails safe for UNVERIFIED/unknown', () {
      expect(VerdictLevelX.fromWire('SCAM'), VerdictLevel.red);
      expect(VerdictLevelX.fromWire('SUSPICIOUS'), VerdictLevel.amber);
      expect(VerdictLevelX.fromWire('UNVERIFIED'), VerdictLevel.amber);
      expect(VerdictLevelX.fromWire('SAFE'), VerdictLevel.green);
      expect(VerdictLevelX.fromWire('unexpected'), VerdictLevel.amber);
    });
  });

  group('PythonEngineConfig', () {
    test('normalizes trailing slashes', () {
      const PythonEngineConfig cfg =
          PythonEngineConfig(baseUrl: 'http://10.0.2.2:8000///');
      expect(cfg.isConfigured, isTrue);
      expect(cfg.normalizedBaseUrl, 'http://10.0.2.2:8000');
    });

    test('empty url is not configured', () {
      const PythonEngineConfig cfg = PythonEngineConfig(baseUrl: '   ');
      expect(cfg.isConfigured, isFalse);
    });
  });

  group('PythonBackendProvider', () {
    test('maps SCAM RiskResult JSON and sends API key + raw QR URI', () async {
      Map<String, dynamic>? sentBody;
      Map<String, String>? sentHeaders;
      Uri? sentUri;

      final MockClient client = MockClient((http.Request req) async {
        sentUri = req.url;
        sentHeaders = req.headers;
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'risk_score': 82.6,
            'verdict': 'SCAM',
            'matched_indicators': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'pattern_kyc_otp',
                'group': 'message_behaviour',
                'severity': 'strong',
                'description': 'Requests OTP under KYC suspension threat',
                'source': 'rules',
                'confidence': 0.9,
                'weight': 30.0,
              },
              <String, dynamic>{
                'id': 'info_only',
                'group': 'sender_authenticity',
                'severity': 'info',
                'description': 'Should not be treated as red flag',
                'source': 'meta',
                'confidence': 0.5,
                'weight': 0.0,
              },
            ],
            'explanation': 'Verdict: SCAM. Requests OTP.',
            'evidence_sources': <String>['rules'],
            'confidence': 0.85,
            'recommended_action': 'Call 1930 immediately.',
            'input_type': 'qr',
            'model_version': 'msg-v1.0',
          }),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      final PythonBackendProvider provider = PythonBackendProvider(
        baseUrl: 'https://kavach.example.com/',
        apiKey: 'secret-token',
        client: client,
      );

      final Verdict v = await provider.analyze(
        const ScanRequest(
          text: 'UPI QR Payee: Fake VPA: scam@ybl',
          rawPayload: 'upi://pay?pa=scam@ybl&am=5000',
          senderTitle: 'Unknown',
          source: ScanSource.qr,
        ),
      );

      expect(sentUri.toString(), 'https://kavach.example.com/v1/scan');
      expect(sentHeaders?['x-api-key'], 'secret-token');
      expect(sentBody?['type'], 'qr');
      expect(sentBody?['value'], 'upi://pay?pa=scam@ybl&am=5000');
      expect(sentBody?['sender'], 'Unknown');

      expect(v.verdict, VerdictLevel.red);
      expect(v.riskScore, 83);
      expect(v.confidence, 0.85);
      expect(v.patternMatched, 'message_behaviour');
      expect(v.redFlags, <String>['Requests OTP under KYC suspension threat']);
      expect(v.recommendedActions, <String>['Call 1930 immediately.']);
      expect(v.provider.provider, AiProvider.pythonEngine);
      expect(v.provider.model, 'msg-v1.0');
    });

    test('maps UNVERIFIED to amber and never downgrades Tier-1 RED', () {
      final Verdict pyVerdict = PythonBackendProvider.parseResponse(
        <String, dynamic>{
          'risk_score': 0.0,
          'verdict': 'UNVERIFIED',
          'matched_indicators': <dynamic>[],
          'explanation': 'No evidence either way.',
          'confidence': 0.2,
          'recommended_action': 'Verify through official app.',
          'input_type': 'url',
          'model_version': 'none',
        },
      );

      expect(pyVerdict.verdict, VerdictLevel.amber);
      expect(pyVerdict.provider.model, 'RiskEngine');

      const Verdict tier1Red = Verdict(
        verdict: VerdictLevel.red,
        riskScore: 72,
        patternMatched: 'kyc_scam',
        confidence: 1.0,
        redFlags: <String>['Local KYC rule matched'],
        explanationNative: 'High risk',
        recommendedActions: <String>['Call 1930'],
        provider: AiProviderInfo(provider: AiProvider.tier1, model: 'on-device'),
      );

      final Verdict merged = VerdictBuild.mergeTier1AndAi(tier1Red, pyVerdict);
      expect(merged.verdict, VerdictLevel.red);
      expect(merged.riskScore, 72);
    });

    test('throws AiProviderException on non-200 HTTP response', () async {
      final MockClient client = MockClient(
        (http.Request req) async => http.Response('Unauthorized', 401),
      );
      final PythonBackendProvider provider = PythonBackendProvider(
        baseUrl: 'http://10.0.2.2:8000',
        client: client,
      );

      expect(
        () => provider.analyze(
          const ScanRequest(text: 'Test message', source: ScanSource.paste),
        ),
        throwsA(isA<AiProviderException>()),
      );
    });
  });
}
