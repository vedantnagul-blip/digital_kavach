import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../local/hive_boxes.dart';

/// Runtime configuration for the Digital Kavach Python FastAPI engine.
///
/// Configure either via build-time `--dart-define`:
/// ```
/// flutter run \
///   --dart-define=KAVACH_PY_API_URL=http://10.0.2.2:8000 \
///   --dart-define=KAVACH_PY_API_KEY=your-secret-key
/// ```
/// or at runtime via Hive `prefs` keys `dev_python_api_url` /
/// `dev_python_api_key`.
@immutable
class PythonEngineConfig {
  const PythonEngineConfig({
    this.baseUrl = '',
    this.apiKey = '',
  });

  static const String _envBaseUrl =
      String.fromEnvironment('KAVACH_PY_API_URL');
  static const String _envApiKey =
      String.fromEnvironment('KAVACH_PY_API_KEY');

  static const String hiveUrlKey = 'dev_python_api_url';
  static const String hiveApiKeyKey = 'dev_python_api_key';

  final String baseUrl;
  final String apiKey;

  bool get isConfigured => normalizedBaseUrl.isNotEmpty;

  String get normalizedBaseUrl {
    String url = baseUrl.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  static PythonEngineConfig fromEnvironment() => const PythonEngineConfig(
        baseUrl: _envBaseUrl,
        apiKey: _envApiKey,
      );

  static PythonEngineConfig load({Box<dynamic>? prefsBox}) {
    String? overrideUrl;
    String? overrideKey;
    if (prefsBox != null) {
      overrideUrl = prefsBox.get(hiveUrlKey) as String?;
      overrideKey = prefsBox.get(hiveApiKeyKey) as String?;
    }

    final String url = (overrideUrl != null && overrideUrl.trim().isNotEmpty)
        ? overrideUrl.trim()
        : _envBaseUrl.trim();
    final String key = (overrideKey != null && overrideKey.trim().isNotEmpty)
        ? overrideKey.trim()
        : _envApiKey.trim();

    return PythonEngineConfig(baseUrl: url, apiKey: key);
  }
}

final Provider<PythonEngineConfig> pythonEngineConfigProvider =
    Provider<PythonEngineConfig>((Ref ref) {
  final Box<dynamic>? box =
      Hive.isBoxOpen(HiveBoxes.prefs) ? Hive.box<dynamic>(HiveBoxes.prefs) : null;
  return PythonEngineConfig.load(prefsBox: box);
});
