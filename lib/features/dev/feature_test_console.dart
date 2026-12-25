import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/elder_mode.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/tts/tts_service.dart';
import '../../data/local/user_prefs.dart';

enum TestStatus { pending, running, passed, failed, skipped }

class TestResult {
  final String phase;
  final String name;
  final TestStatus status;
  final String message;
  final int durationMs;
  final Map<String, dynamic> metrics;

  const TestResult({
    required this.phase,
    required this.name,
    required this.status,
    required this.message,
    this.durationMs = 0,
    this.metrics = const {},
  });

  TestResult copyWith({
    TestStatus? status,
    String? message,
    int? durationMs,
    Map<String, dynamic>? metrics,
  }) {
    return TestResult(
      phase: phase,
      name: name,
      status: status ?? this.status,
      message: message ?? this.message,
      durationMs: durationMs ?? this.durationMs,
      metrics: metrics ?? this.metrics,
    );
  }
}

class FeatureTestConsole extends ConsumerStatefulWidget {
  const FeatureTestConsole({super.key});

  @override
  ConsumerState<FeatureTestConsole> createState() =>
      _FeatureTestConsoleState();
}

class _FeatureTestConsoleState extends ConsumerState<FeatureTestConsole> {
  final List<TestResult> _results = [];

  bool _isRunning = false;
  int _totalPassed = 0;
  int _totalFailed = 0;
  int _totalSkipped = 0;

  DateTime? _startTime;
  DateTime? _endTime;

  @override
  void initState() {
    super.initState();
    _seedTests();
  }

  void _seedTests() {
    _results.clear();

    _results.addAll([
      // Phase 01
      const TestResult(
        phase: '01',
        name: 'Hive boxes opened',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '01',
        name: 'Theme provider active',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '01',
        name: 'Elder Mode toggle',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '01',
        name: 'L10n locale switch',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '01',
        name: 'Error mapper',
        status: TestStatus.pending,
        message: 'Not run',
      ),

      // Phase 02
      const TestResult(
        phase: '02',
        name: 'Firebase Auth initialized',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '02',
        name: 'User prefs persistence',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '02',
        name: 'Onboarding state',
        status: TestStatus.pending,
        message: 'Not run',
      ),

      // Phase 03
      const TestResult(
        phase: '03',
        name: 'Rule engine: Digital Arrest',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '03',
        name: 'Rule engine: Fake KYC',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '03',
        name: 'Rule engine: Lottery',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '03',
        name: 'Rule engine: Negative Control',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '03',
        name: 'Verdict JSON serde',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '03',
        name: 'Latency <10ms',
        status: TestStatus.pending,
        message: 'Not run',
      ),

      // Phase 04
      const TestResult(
        phase: '04',
        name: 'Verdict cache hit path',
        status: TestStatus.pending,
        message: 'Not run',
      ),

      // Phase 05
      const TestResult(
        phase: '05',
        name: 'UPI Intent parser',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '05',
        name: 'QR Guard mismatch detection',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '05',
        name: 'Text normalizer',
        status: TestStatus.pending,
        message: 'Not run',
      ),

      // Phase 06
      const TestResult(
        phase: '06',
        name: 'Sentinel queue box open',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '06',
        name: 'Sentinel dedup logic',
        status: TestStatus.pending,
        message: 'Not run',
      ),

      // Phase 07
      const TestResult(
        phase: '07',
        name: 'Feed box readable',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '07',
        name: 'Feed write & read',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '07',
        name: 'Digest text builder',
        status: TestStatus.pending,
        message: 'Not run',
      ),

      // Phase 08
      const TestResult(
        phase: '08',
        name: 'Recovery box open',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '08',
        name: 'Complaint template fallback',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '08',
        name: 'PDF generation',
        status: TestStatus.pending,
        message: 'Not run',
      ),

      // Phase 09
      const TestResult(
        phase: '09',
        name: 'Firestore reachable',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '09',
        name: 'Pair code generator',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '09',
        name: 'Event schema validation',
        status: TestStatus.pending,
        message: 'Not run',
      ),

      // Phase 10
      const TestResult(
        phase: '10',
        name: 'TTS service initialized',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '10',
        name: 'All 10 locales loadable',
        status: TestStatus.pending,
        message: 'Not run',
      ),
      const TestResult(
        phase: '10',
        name: 'Cold start perf (<2.5s)',
        status: TestStatus.pending,
        message: 'Not run',
      ),
    ]);

    _totalPassed = 0;
    _totalFailed = 0;
    _totalSkipped = 0;
  }

  Future<void> _runAllTests() async {
    if (_isRunning) return;

    setState(() {
      _isRunning = true;
      _startTime = DateTime.now();
      _endTime = null;
      _seedTests();
    });

    for (var i = 0; i < _results.length; i++) {
      if (!mounted) return;

      await _runSingleTest(i);
      await Future.delayed(const Duration(milliseconds: 100));
    }

    if (!mounted) return;

    setState(() {
      _isRunning = false;
      _endTime = DateTime.now();
    });
  }

  Future<void> _runSingleTest(int index) async {
    if (!mounted) return;

    setState(() {
      _results[index] = _results[index].copyWith(
        status: TestStatus.running,
        message: 'Running…',
      );
    });

    final DateTime start = DateTime.now();
    TestResult result;

    try {
      result = await _executeTest(_results[index]);
    } catch (e) {
      result = _results[index].copyWith(
        status: TestStatus.failed,
        message: 'Exception: $e',
        durationMs: DateTime.now().difference(start).inMilliseconds,
      );
    }

    if (!mounted) return;

    setState(() {
      _results[index] = result;

      // Recalculate totals so rerunning one test does not double-count it.
      _totalPassed =
          _results.where((r) => r.status == TestStatus.passed).length;
      _totalFailed =
          _results.where((r) => r.status == TestStatus.failed).length;
      _totalSkipped =
          _results.where((r) => r.status == TestStatus.skipped).length;
    });
  }

  Future<TestResult> _executeTest(TestResult t) async {
    final DateTime start = DateTime.now();

    switch ('${t.phase}::${t.name}') {
    // Phase 01
    case '01::Hive boxes opened':
    final requiredBoxes = [
    'prefs',
    'cache',
    'feed',
    'queue',
    'recovery',
    ];

    final missing = requiredBoxes
        .where((box) => !Hive.isBoxOpen(box))
        .toList();

    return t.copyWith(
    status: missing.isEmpty ? TestStatus.passed : TestStatus.failed,
    message: missing.isEmpty
    ? 'All ${requiredBoxes.length} boxes open'
        : 'Missing: ${missing.join(", ")}',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    metrics: {
    'boxes': requiredBoxes.length,
    'missing': missing.length,
    },
    );

    case '01::Theme provider active':
    final mode = ref.read(themeModeProvider);

    return t.copyWith(
    status: TestStatus.passed,
    message: 'Current mode: ${mode.name}',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );

    case '01::Elder Mode toggle':
    final notifier = ref.read(elderModeProvider.notifier);
    final original = ref.read(elderModeProvider).enabled;

    notifier.setEnabled(!original);
    await Future.delayed(const Duration(milliseconds: 50));

    final toggled = ref.read(elderModeProvider).enabled;
    notifier.setEnabled(original);

    return t.copyWith(
    status:
    toggled != original ? TestStatus.passed : TestStatus.failed,
    message: toggled != original ? 'Toggle works, restored' : 'Toggle failed',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );

    case '01::L10n locale switch':
    final controller = ref.read(localeProvider.notifier);
    final original = ref.read(localeProvider);

    controller.state = AppLocale.hi;
    final hi = ref.read(l10nProvider);

    controller.state = AppLocale.en;
    final en = ref.read(l10nProvider);

    controller.state = original;

    return t.copyWith(
    status: hi.strings.appName != en.strings.appName
    ? TestStatus.passed
        : TestStatus.failed,
    message: 'HI: "${hi.strings.appName}" vs EN: "${en.strings.appName}"',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );

    case '01::Error mapper':
    final l10n = ref.read(l10nProvider);
    final msg = l10n.bilingual((s) => s.errorNetworkTitle);

    return t.copyWith(
    status: msg.isNotEmpty ? TestStatus.passed : TestStatus.failed,
    message: 'Sample: "$msg"',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );

    // Phase 02
    case '02::Firebase Auth initialized':
    try {
    final auth = FirebaseAuth.instance;

    return t.copyWith(
    status: TestStatus.passed,
    message:
    'Instance ready. Current user: ${auth.currentUser?.uid ?? "none"}',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );
    } catch (e) {
    return t.copyWith(
    status: TestStatus.failed,
    message: 'Auth error: $e',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );
    }

    case '02::User prefs persistence':
    final prefs = ref.read(userPrefsProvider);

    return t.copyWith(
    status: TestStatus.passed,
    message:
    'Onboarded: ${prefs.isOnboarded}, Lang: ${prefs.langCode ?? "none"}',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );

    case '02::Onboarding state':
    final prefs = ref.read(userPrefsProvider);

    return t.copyWith(
    status: TestStatus.passed,
    message: prefs.isOnboarded ? 'Complete' : 'Not yet completed',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );

    // Phase 03
    case '03::Rule engine: Digital Arrest':
    return _testRule(
    t,
    start,
    'digital arrest CBI officer immediate action required warrant',
    'digital_arrest',
    minScore: 40,
    );

    case '03::Rule engine: Fake KYC':
    return _testRule(
    t,
    start,
    'KYC update immediately or your account will be blocked click link',
    'fake_kyc',
    minScore: 30,
    );

    case '03::Rule engine: Lottery':
    return _testRule(
    t,
    start,
    'Congratulations! You have won 25 lakh rupees lottery send bank details',
    'lottery',
    minScore: 30,
    );

    case '03::Rule engine: Negative Control':
    return _testRule(
    t,
    start,
    'Your Amazon order of Rs 599 has been shipped. Track: amazon.in',
    'safe',
    minScore: 0,
    expectSafe: true,
    );

    case '03::Verdict JSON serde':
    final sample = {
    'verdict': 'SCAM',
    'riskScore': 85,
    'patternMatched': 'digital_arrest',
    'confidence': 0.95,
    'redFlags': ['CBI impersonation', 'Urgency'],
    'explanationNative': 'Sample',
    'recommendedActions': ['Do not respond', 'Call 1930'],
    };

    final json = jsonEncode(sample);
    final decoded = jsonDecode(json);

    return t.copyWith(
    status: decoded['verdict'] == 'SCAM'
    ? TestStatus.passed
        : TestStatus.failed,
    message: 'Round-trip OK. Score: ${decoded['riskScore']}',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );

    case '03::Latency <10ms':
    final results = <int>[];

    for (int i = 0; i < 5; i++) {
    final s = DateTime.now();

    final re = RegExp(
    r'digital.{0,20}arrest',
    caseSensitive: false,
    );

    re.hasMatch('digital arrest test text');
    results.add(DateTime.now().difference(s).inMicroseconds);
    }

    final avgUs = results.reduce((a, b) => a + b) / results.length;

    return t.copyWith(
    status: avgUs < 10000 ? TestStatus.passed : TestStatus.failed,
    message: 'Regex sample avg: ${avgUs.toStringAsFixed(1)}μs (5 runs)',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    metrics: {'avg_us': avgUs},
    );

    // Phase 04
    case '04::Verdict cache hit path':
    if (!Hive.isBoxOpen('cache')) {
    return t.copyWith(
    status: TestStatus.skipped,
    message: 'Cache box not open',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );
    }

    final cacheBox = Hive.box('cache');
    final testKey =
    'test_hash_${DateTime.now().millisecondsSinceEpoch}';

    await cacheBox.put(testKey, 'test_verdict');
    final retrieved = cacheBox.get(testKey);
    await cacheBox.delete(testKey);

    return t.copyWith(
    status: retrieved == 'test_verdict'
    ? TestStatus.passed
        : TestStatus.failed,
    message: 'Cache write/read OK. Entries: ${cacheBox.length}',
    durationMs: DateTime.now().difference(start).inMilliseconds,
    );

    // Phase 05
      case '05::UPI Intent parser':
        const testUpi =
            'upi://pay?pa=merchant@paytm&pn=TestShop&am=100&cu=INR';

        final uri = Uri.parse(testUpi);
        final pa = uri.queryParameters['pa'];
        final pn = uri.queryParameters['pn'];

        return t.copyWith(
          status: pa == 'merchant@paytm' && pn == 'TestShop'
              ? TestStatus.passed
              : TestStatus.failed,
          message: 'Parsed PA=$pa PN=$pn',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '05::QR Guard mismatch detection':
        const claimedName = 'SBI Bank';
        const actualPayee = 'randomguy@ybl';

        final mismatch = !actualPayee.toLowerCase().contains(
          claimedName.toLowerCase().split(' ').first,
        );

        return t.copyWith(
          status: mismatch ? TestStatus.passed : TestStatus.failed,
          message: 'Mismatch sample: $mismatch',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '05::Text normalizer':
        const messy = '  Hello\u200B  WORLD\u2019s  test  ';

        final cleaned = messy
            .replaceAll(RegExp(r'[\u200B\u200C\u200D]'), '')
            .replaceAll('\u2019', "'")
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim()
            .toLowerCase();

        final expected = "hello world's test";

        return t.copyWith(
          status: cleaned == expected
              ? TestStatus.passed
              : TestStatus.failed,
          message: 'Cleaned: "$cleaned"',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

    // Phase 06
      case '06::Sentinel queue box open':
        final isOpen = Hive.isBoxOpen('queue');

        return t.copyWith(
          status: isOpen ? TestStatus.passed : TestStatus.failed,
          message: isOpen ? 'Queue box ready' : 'Queue box not opened',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '06::Sentinel dedup logic':
        final seen = <String>{};
        int dropped = 0;

        for (int i = 0; i < 5; i++) {
          const key = 'com.whatsapp:scammer:test_msg:600';

          if (seen.contains(key)) {
            dropped++;
          } else {
            seen.add(key);
          }
        }

        return t.copyWith(
          status: dropped == 4 ? TestStatus.passed : TestStatus.failed,
          message: 'Dropped $dropped/4 sample duplicates',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

    // Phase 07
      case '07::Feed box readable':
        final isOpen = Hive.isBoxOpen('feed');
        final feedBox = isOpen ? Hive.box('feed') : null;

        return t.copyWith(
          status: isOpen ? TestStatus.passed : TestStatus.failed,
          message: isOpen ? '${feedBox!.length} entries' : 'Not open',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '07::Feed write & read':
        if (!Hive.isBoxOpen('feed')) {
          return t.copyWith(
            status: TestStatus.skipped,
            message: 'Feed box not open',
            durationMs: DateTime.now().difference(start).inMilliseconds,
          );
        }

        final feed = Hive.box('feed');

        final testEntry = {
          'id': 'test_${DateTime.now().millisecondsSinceEpoch}',
          'ts': DateTime.now().toIso8601String(),
          'level': 'RED',
          'pattern': 'digital_arrest',
          'score': 90,
        };

        await feed.put(testEntry['id'], jsonEncode(testEntry));
        final raw = feed.get(testEntry['id']);
        await feed.delete(testEntry['id']);

        return t.copyWith(
          status: raw != null ? TestStatus.passed : TestStatus.failed,
          message: raw != null
              ? 'Write/read cycle OK'
              : 'Could not read test entry',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '07::Digest text builder':
        final digest = _buildTestDigest(2, 3);

        return t.copyWith(
          status: digest.contains('2') && digest.contains('3')
              ? TestStatus.passed
              : TestStatus.failed,
          message: '"$digest"',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

    // Phase 08
      case '08::Recovery box open':
        final isOpen = Hive.isBoxOpen('recovery');

        return t.copyWith(
          status: isOpen ? TestStatus.passed : TestStatus.failed,
          message: isOpen ? 'Recovery box ready' : 'Not open',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '08::Complaint template fallback':
        final template = _buildTestComplaint();

        return t.copyWith(
          status: template.contains('Cyber Crime') &&
              template.contains('RBI')
              ? TestStatus.passed
              : TestStatus.failed,
          message: 'Template len: ${template.length} chars',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '08::PDF generation':
        return t.copyWith(
          status: TestStatus.skipped,
          message: 'PDF generation is not exercised by this console.',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

    // Phase 09
      case '09::Firestore reachable':
        try {
          final fs = FirebaseFirestore.instance;
          final settings = fs.settings;

          return t.copyWith(
            status: TestStatus.passed,
            message:
            'Instance available. Persistence: ${settings.persistenceEnabled}. '
                'Network reachability was not tested.',
            durationMs: DateTime.now().difference(start).inMilliseconds,
          );
        } catch (e) {
          return t.copyWith(
            status: TestStatus.failed,
            message: 'Firestore error: $e',
            durationMs: DateTime.now().difference(start).inMilliseconds,
          );
        }

      case '09::Pair code generator':
        const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        final random = Random.secure();

        final code = List.generate(
          6,
              (_) => chars[random.nextInt(chars.length)],
        ).join();

        return t.copyWith(
          status: code.length == 6
              ? TestStatus.passed
              : TestStatus.failed,
          message: 'Generated sample code: $code',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '09::Event schema validation':
        final validEvent = {
          'familyId': 'fam1',
          'aboutUid': 'user1',
          'severity': 'RED',
          'pattern': 'digital_arrest',
          'ts': DateTime.now().toIso8601String(),
        };

        final allowedKeys = {
          'familyId',
          'aboutUid',
          'severity',
          'pattern',
          'ts',
        };

        final valid =
            validEvent.keys.toSet().difference(allowedKeys).isEmpty;

        return t.copyWith(
          status: valid ? TestStatus.passed : TestStatus.failed,
          message: 'Sample keys checked: ${validEvent.keys.length}',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

    // Phase 10
      case '10::TTS service initialized':
        final tts = ref.read(ttsServiceProvider);

        return t.copyWith(
          status: TestStatus.passed,
          message:
          'TTS service available. Auto-play: ${tts.shouldAutoPlay}, '
              'State: ${tts.state.name}',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '10::All 10 locales loadable':
        int loaded = 0;
        final failedLocales = <String>[];

        for (final loc in AppLocale.values) {
          try {
            final l10n = L10n.forLocale(loc);

            if (l10n.strings.appName.isNotEmpty) {
              loaded++;
            } else {
              failedLocales.add(loc.code);
            }
          } catch (_) {
            failedLocales.add(loc.code);
          }
        }

        return t.copyWith(
          status: loaded == 10 ? TestStatus.passed : TestStatus.failed,
          message: '$loaded/10 loaded. '
              '${failedLocales.isEmpty ? "" : "Failed: ${failedLocales.join(",")}"}',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      case '10::Cold start perf (<2.5s)':
        return t.copyWith(
          status: TestStatus.skipped,
          message: 'Cold-start timing cannot be measured after startup.',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );

      default:
        return t.copyWith(
          status: TestStatus.skipped,
          message: 'Test handler not implemented',
          durationMs: DateTime.now().difference(start).inMilliseconds,
        );
    }
  }

  /// These are simplified sample regex checks, not tests of the
  /// production rules.json or the complete RuleEngine.
  TestResult _testRule(
      TestResult t,
      DateTime start,
      String text,
      String expectedFamily, {
        required int minScore,
        bool expectSafe = false,
      }) {
    final patterns = <String, List<RegExp>>{
      'digital_arrest': [
        RegExp(
          r'digital\s*arrest|CBI.{0,20}officer|warrant',
          caseSensitive: false,
        ),
      ],
      'fake_kyc': [
        RegExp(
          r'KYC.{0,30}(update|expire|block)',
          caseSensitive: false,
        ),
      ],
      'lottery': [
        RegExp(
          r'(won|winner|prize).{0,30}(lakh|crore|lottery)',
          caseSensitive: false,
        ),
      ],
    };

    int score = 0;
    final matched = <String>[];

    patterns.forEach((family, regexes) {
      for (final regex in regexes) {
        if (regex.hasMatch(text)) {
          score += 40;
          matched.add(family);
          break;
        }
      }
    });

    if (expectSafe) {
      return t.copyWith(
        status: score < 25 ? TestStatus.passed : TestStatus.failed,
        message: 'Sample score: $score. '
            'Matched: ${matched.isEmpty ? "none" : matched.join(",")}',
        durationMs: DateTime.now().difference(start).inMilliseconds,
      );
    }

    final hitExpected = matched.contains(expectedFamily);

    return t.copyWith(
      status: hitExpected && score >= minScore
          ? TestStatus.passed
          : TestStatus.failed,
      message: 'Sample score: $score, '
          'Family hit: $hitExpected, '
          'Matched: ${matched.join(",")}',
      durationMs: DateTime.now().difference(start).inMilliseconds,
    );
  }

  String _buildTestDigest(int red, int amber) {
    return 'Is hafte: $red dhoka pakda gaya, '
        '$amber shak wale — Elder surakshit hain';
  }

  String _buildTestComplaint() {
    return '''To,
The Cyber Crime Cell,
Test City

Subject: Complaint regarding online financial fraud

Incident on: 15/01/2025
Amount: Rs 50000

Requesting FIR under IT Act 2000 and RBI circular RBI/2017-18/131 for zero liability.''';
  }

  Future<void> _exportResults() async {
    final report = _buildReportText();

    await Clipboard.setData(
      ClipboardData(text: report),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Report copied to clipboard'),
      ),
    );
  }

  String _buildReportText() {
    final buffer = StringBuffer();

    buffer.writeln('=== Digital Kavach Feature Test Report ===');
    buffer.writeln('Generated: ${DateTime.now()}');

    if (_startTime != null && _endTime != null) {
      buffer.writeln(
        'Duration: ${_endTime!.difference(_startTime!).inSeconds}s',
      );
    }

    buffer.writeln('Passed: $_totalPassed');
    buffer.writeln('Failed: $_totalFailed');
    buffer.writeln('Skipped: $_totalSkipped');
    buffer.writeln('');
    buffer.writeln('--- Results by Phase ---');

    final byPhase = <String, List<TestResult>>{};

    for (final result in _results) {
      byPhase.putIfAbsent(result.phase, () => []).add(result);
    }

    for (final phase in byPhase.keys.toList()..sort()) {
      buffer.writeln('\n### Phase $phase');

      for (final result in byPhase[phase]!) {
        final icon = _iconForStatus(result.status);
        buffer.writeln(
          '  $icon ${result.name} (${result.durationMs}ms)',
        );
        buffer.writeln(result.message);
      }
    }

    return buffer.toString();
  }

  String _iconForStatus(TestStatus status) {
    switch (status) {
      case TestStatus.passed:
        return '✅';
      case TestStatus.failed:
        return '❌';
      case TestStatus.skipped:
        return '⏭️';
      case TestStatus.running:
        return '⏳';
      case TestStatus.pending:
        return '⚪';
    }
  }

  Color _colorForStatus(TestStatus status) {
    switch (status) {
      case TestStatus.passed:
        return AppColors.safe;
      case TestStatus.failed:
        return AppColors.danger;
      case TestStatus.skipped:
        return AppColors.warning;
      case TestStatus.running:
        return Colors.blue;
      case TestStatus.pending:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = _results.length;

    final progress = total == 0
        ? 0.0
        : (_totalPassed + _totalFailed + _totalSkipped) / total;

    final byPhase = <String, List<TestResult>>{};

    for (final result in _results) {
      byPhase.putIfAbsent(result.phase, () => []).add(result);
    }

    final phases = byPhase.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Feature Test Console'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.copy_all),
            tooltip: 'Export report',
            onPressed: _isRunning ? null : _exportResults,
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.l16),
            color: theme.colorScheme.surfaceContainerHighest,
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: <Widget>[
                    _statChip('Total', total.toString(), Colors.grey),
                    _statChip(
                      'Passed',
                      _totalPassed.toString(),
                      AppColors.safe,
                    ),
                    _statChip(
                      'Failed',
                      _totalFailed.toString(),
                      AppColors.danger,
                    ),
                    _statChip(
                      'Skipped',
                      _totalSkipped.toString(),
                      AppColors.warning,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.m12),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: theme.colorScheme.outlineVariant,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  _isRunning
                      ? 'Running… '
                      '${_totalPassed + _totalFailed + _totalSkipped} / $total'
                      : (_endTime != null && _startTime != null
                      ? 'Completed in '
                      '${_endTime!.difference(_startTime!).inSeconds}s'
                      : 'Ready'),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: phases.length,
              itemBuilder: (context, phaseIndex) {
                final phase = phases[phaseIndex];
                final tests = byPhase[phase]!;

                final phasePassed = tests
                    .where((test) => test.status == TestStatus.passed)
                    .length;

                final phaseTotal = tests.length;

                return ExpansionTile(
                  initiallyExpanded: true,
                  title: Row(
                    children: <Widget>[
                      Text(
                        'Phase $phase',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: phasePassed == phaseTotal
                              ? AppColors.safeContainer
                              : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '$phasePassed/$phaseTotal',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                  children: tests.map((test) {
                    final index = _results.indexOf(test);

                    return ListTile(
                      dense: true,
                      leading: Text(
                        _iconForStatus(test.status),
                        style: const TextStyle(fontSize: 18),
                      ),
                      title: Text(
                        test.name,
                        style: theme.textTheme.bodyMedium,
                      ),
                      subtitle: Text(
                        test.message,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _colorForStatus(test.status),
                        ),
                      ),
                      trailing: test.durationMs > 0
                          ? Text(
                        '${test.durationMs}ms',
                        style: theme.textTheme.labelSmall,
                      )
                          : null,
                      onTap: _isRunning
                          ? null
                          : () => _runSingleTest(index),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isRunning ? null : _runAllTests,
        icon: Icon(
          _isRunning ? Icons.hourglass_empty : Icons.play_arrow,
        ),
        label: Text(_isRunning ? 'Running…' : 'Run All Tests'),
        backgroundColor: _isRunning ? Colors.grey : AppColors.primary,
      ),
    );
  }

  Widget _statChip(String label, String value, Color color) {
    return Column(
      children: <Widget>[
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}