import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/kavach_button.dart';
import '../../data/detection/python_detection_models.dart';
import '../../data/detection/python_detection_service.dart';
import '../scanner/models/verdict.dart';
import '../scanner/widgets/engine_status_banner.dart';

/// Developer screen for validating the embedded Android Python engine
/// (Contract v1.0.0) directly on-device: health, custom scans, and a quick
/// multilingual smoke/latency suite.
class PythonEngineDevScreen extends ConsumerStatefulWidget {
  const PythonEngineDevScreen({super.key});

  @override
  ConsumerState<PythonEngineDevScreen> createState() =>
      _PythonEngineDevScreenState();
}

class _SmokeCase {
  const _SmokeCase({
    required this.id,
    required this.type,
    required this.value,
    required this.expectedVerdict,
  });

  final String id;
  final String type;
  final String value;
  final String expectedVerdict;
}

class _PythonEngineDevScreenState extends ConsumerState<PythonEngineDevScreen> {
  static const List<_SmokeCase> _smokeCases = <_SmokeCase>[
    _SmokeCase(
      id: 'msg_en_kyc_scam',
      type: 'message',
      value: 'URGENT: Your SBI KYC is expired! Share OTP immediately or account blocked: http://sbi-kyc-update.xyz',
      expectedVerdict: 'SCAM',
    ),
    _SmokeCase(
      id: 'msg_en_guard_otp',
      type: 'message',
      value: 'Your OTP is 482910. Do NOT share this OTP with anyone. Bank never asks for OTP.',
      expectedVerdict: 'SAFE',
    ),
    _SmokeCase(
      id: 'msg_hi_guard_otp',
      type: 'message',
      value: 'आपका OTP 739104 है। कृपया इसे किसी के साथ साझा न करें। बैंक कभी भी OTP नहीं मांगता।',
      expectedVerdict: 'SAFE',
    ),
    _SmokeCase(
      id: 'msg_mr_guard_otp',
      type: 'message',
      value: 'तुमचा OTP 192837 आहे. तो कोणाशीही शेअर करू नका. बँक कधीही OTP विचारत नाही.',
      expectedVerdict: 'SAFE',
    ),
    _SmokeCase(
      id: 'url_unknown',
      type: 'url',
      value: 'https://random-unlisted-example-site-98123.org/info',
      expectedVerdict: 'UNVERIFIED',
    ),
    _SmokeCase(
      id: 'url_javascript',
      type: 'url',
      value: 'javascript:alert(document.cookie)',
      expectedVerdict: 'UNVERIFIED',
    ),
  ];

  final TextEditingController _inputCtrl = TextEditingController();
  String _selectedType = 'auto';
  bool _busy = false;
  EngineHealth? _health;
  String _output = '';
  double? _coldInitMs;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _runInitializeAndHealth() async {
    setState(() => _busy = true);
    final Stopwatch sw = Stopwatch()..start();
    final EngineHealth h =
        await ref.read(pythonDetectionServiceProvider).initialize();
    sw.stop();
    if (!mounted) return;
    setState(() {
      _health = h;
      _coldInitMs = sw.elapsedMicroseconds / 1000.0;
      _output = const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
        'init_ms': _coldInitMs,
        'status': h.status,
        'engine_initialized': h.engineInitialized,
        'android_runtime_verified': h.androidRuntimeVerified,
        'knowledge_base_ok': h.knowledgeBaseOk,
        'ml_inference_enabled': h.mlInferenceEnabled,
        'rules_only_mode': h.rulesOnlyMode,
        'database_present': h.databasePresent,
        'database_populated': h.databasePopulated,
        'python_version': h.pythonVersion,
        'init_error': h.initError,
      });
      _busy = false;
    });
  }

  Future<void> _runCustomScan() async {
    final String value = _inputCtrl.text.trim();
    if (value.isEmpty) return;
    setState(() => _busy = true);
    final Stopwatch sw = Stopwatch()..start();
    final DetectionEnvelope env = await ref
        .read(pythonDetectionServiceProvider)
        .scan(value: value, type: _selectedType);
    sw.stop();
    if (!mounted) return;
    final Verdict? v = env.result?.toVerdict();
    setState(() {
      _output = const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
        'schema_version': env.schemaVersion,
        'request_id': env.requestId,
        'status': env.status.wire,
        'roundtrip_ms': sw.elapsedMicroseconds / 1000.0,
        'engine_duration_ms': env.durationMs,
        if (env.result != null) ...<String, dynamic>{
          'raw_verdict': env.result!.rawVerdict,
          'risk_score': env.result!.riskScore,
          'confidence': env.result!.confidence,
          'input_type': env.result!.inputType,
          'model_version': env.result!.modelVersion,
          'indicator_count': env.result!.matchedIndicators.length,
        },
        if (v != null) 'flutter_verdict_level': v.verdict.name,
        if (env.error != null)
          'error': <String, dynamic>{
            'code': env.error!.code,
            'message': env.error!.message,
            'retryable': env.error!.retryable,
          },
      });
      _busy = false;
    });
  }

  Future<void> _runSmokeSuite() async {
    setState(() => _busy = true);
    final PythonDetectionService svc = ref.read(pythonDetectionServiceProvider);
    final List<double> latenciesMs = <double>[];
    final List<Map<String, dynamic>> rows = <Map<String, dynamic>>[];
    int passed = 0;

    for (final _SmokeCase c in _smokeCases) {
      final Stopwatch sw = Stopwatch()..start();
      final DetectionEnvelope env = await svc.scan(
        value: c.value,
        type: c.type,
        requestId: 'smoke-${c.id}',
      );
      sw.stop();
      final double ms = sw.elapsedMicroseconds / 1000.0;
      latenciesMs.add(ms);
      final String actual = env.result?.rawVerdict ?? env.status.wire;
      final bool ok = env.isOk && actual == c.expectedVerdict;
      if (ok) passed++;
      rows.add(<String, dynamic>{
        'id': c.id,
        'expected': c.expectedVerdict,
        'actual': actual,
        'score': env.result?.riskScore,
        'ok': ok,
        'ms': double.parse(ms.toStringAsFixed(2)),
      });
    }

    latenciesMs.sort();
    final double median = latenciesMs.isEmpty
        ? 0.0
        : latenciesMs[latenciesMs.length ~/ 2];
    final double maxMs = latenciesMs.isEmpty ? 0.0 : latenciesMs.last;

    if (!mounted) return;
    setState(() {
      _output = const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
        'suite': 'android_smoke_6',
        'passed': passed,
        'total': _smokeCases.length,
        'median_ms': double.parse(median.toStringAsFixed(2)),
        'max_ms': double.parse(maxMs.toStringAsFixed(2)),
        'results': rows,
      });
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Embedded Python Diagnostics'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l16),
        children: <Widget>[
          if (_health != null) ...<Widget>[
            EngineStatusBanner.fromHealth(_health!, onRetry: _runInitializeAndHealth),
            const SizedBox(height: AppSpacing.m12),
          ],
          KavachButton(
            label: 'Initialize & Check Health',
            icon: Icons.health_and_safety_rounded,
            onPressed: _busy ? null : _runInitializeAndHealth,
          ),
          const SizedBox(height: AppSpacing.s8),
          KavachButton(
            label: 'Run 6-Case On-Device Smoke & Latency Suite',
            variant: KavachButtonVariant.outlined,
            icon: Icons.speed_rounded,
            onPressed: _busy ? null : _runSmokeSuite,
          ),
          const SizedBox(height: AppSpacing.l16),
          Text('Custom Contract v1.0.0 Scan', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.s8),
          DropdownButtonFormField<String>(
            value: _selectedType,
            decoration: const InputDecoration(
              labelText: 'Input Type',
              border: OutlineInputBorder(),
            ),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem(value: 'auto', child: Text('auto')),
              DropdownMenuItem(value: 'message', child: Text('message')),
              DropdownMenuItem(value: 'url', child: Text('url')),
              DropdownMenuItem(value: 'qr', child: Text('qr')),
              DropdownMenuItem(value: 'domain', child: Text('domain')),
            ],
            onChanged: (String? v) {
              if (v != null) setState(() => _selectedType = v);
            },
          ),
          const SizedBox(height: AppSpacing.s8),
          TextField(
            controller: _inputCtrl,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Payload (never logged)',
              hintText: 'Paste SMS, URL, domain, or upi:// QR payload',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          KavachButton(
            label: 'Scan via Python Bridge',
            icon: Icons.security_rounded,
            onPressed: _busy ? null : _runCustomScan,
          ),
          const SizedBox(height: AppSpacing.l16),
          if (_busy)
            const Center(child: CircularProgressIndicator())
          else if (_output.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.m12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBlue.withOpacity(0.35)),
              ),
              child: SelectableText(
                _output,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
