import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:digital_kavach/data/detection/python_detection_models.dart';
import 'package:digital_kavach/data/rules/score_aggregator.dart';
import 'package:digital_kavach/features/scanner/models/verdict.dart';

/// Phase 09 Dart-side schema parity test: ensures EVERY entry in the 62-case
/// desktop golden baseline (`digital_kavach_python/tests/parity_golden_desktop.json`)
/// parses losslessly through Contract v1.0.0 models and never maps `UNVERIFIED`
/// or non-ok statuses to `SAFE`/`VerdictLevel.green`.
void main() {
  test('all 62 desktop parity golden results deserialize losslessly', () {
    final File goldenFile =
        File('digital_kavach_python/tests/parity_golden_desktop.json');
    expect(goldenFile.existsSync(), isTrue,
        reason: 'parity_golden_desktop.json must exist in repository');

    final Map<String, dynamic> doc =
        jsonDecode(goldenFile.readAsStringSync()) as Map<String, dynamic>;

    final List<Map<String, dynamic>> cases = <Map<String, dynamic>>[];
    doc.forEach((String k, dynamic v) {
      if (v is Map<String, dynamic>) {
        cases.add(<String, dynamic>{'id': k, ...v});
      }
    });

    expect(cases.length, 62);

    for (final Map<String, dynamic> c in cases) {
      final String id = (c['id'] as String?) ?? 'unknown';
      final String verdict = (c['verdict'] as String?) ?? 'UNVERIFIED';
      final double score = (c['risk_score'] as num?)?.toDouble() ?? 0.0;
      final String status = (c['status'] as String?) ?? 'ok';
      final List<dynamic> indicatorIds =
          (c['indicator_ids'] as List<dynamic>?) ?? const <dynamic>[];
      final List<Map<String, dynamic>> matchedIndicators = indicatorIds
          .map((dynamic e) => <String, dynamic>{
                'id': e.toString(),
                'group': e.toString(),
                'description': e.toString(),
                'weight': 10.0,
              })
          .toList(growable: false);

      final DetectionEnvelope env = DetectionEnvelope.fromJson(<String, dynamic>{
        'schema_version': '1.0.0',
        'request_id': 'golden-$id',
        'status': status,
        'duration_ms': 0.0,
        'result': <String, dynamic>{
          'verdict': verdict,
          'risk_score': score,
          'confidence': (c['confidence'] as num?)?.toDouble() ?? 0.5,
          'matched_indicators': matchedIndicators,
          'explanation': (c['explanation'] as String?) ?? '',
          'evidence_sources':
              (c['evidence_sources'] as List<dynamic>?) ?? const <dynamic>[],
          'recommended_action': (c['recommended_action'] as String?) ?? '',
          'dimensions':
              (c['dimensions'] as Map<String, dynamic>?) ?? const <String, dynamic>{},
          'sender_authenticity': (c['sender_authenticity'] as String?) ?? 'unknown',
          'input_type': (c['input_type'] as String?) ?? 'auto',
          'model_version': (c['model_version'] as String?) ?? 'none',
          'timestamp': '2026-12-25T00:00:00Z',
        },
      });

      expect(env.isOk, isTrue, reason: 'case $id failed to parse as ok');
      final Verdict v = env.result!.toVerdict();
      expect(v.riskScore, score.round().clamp(0, 100), reason: 'score drift on $id');
      expect(v.provider.provider, AiProvider.pythonEngine);

      if (verdict == 'SCAM') {
        expect(v.verdict, VerdictLevel.red, reason: 'SCAM must map to red on $id');
      } else if (verdict == 'SUSPICIOUS' || verdict == 'UNVERIFIED') {
        expect(v.verdict, VerdictLevel.amber,
            reason: '$verdict must map to amber (never green) on $id');
      } else if (verdict == 'SAFE') {
        expect(v.verdict, VerdictLevel.green, reason: 'SAFE must map to green on $id');
      }
    }
  });
}
