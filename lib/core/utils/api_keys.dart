/// Optional build-time AI API keys and model overrides.
///
/// Provide values via `--dart-define` rather than committing secrets to Git:
/// ```
/// flutter run --dart-define=GEMINI_API_KEY=... --dart-define=GROQ_API_KEY=...
/// ```
class ApiKeys {
  const ApiKeys._();

  static const String gemini = String.fromEnvironment('GEMINI_API_KEY');
  static const String grok = String.fromEnvironment('GROK_API_KEY');
  static const String groq = String.fromEnvironment('GROQ_API_KEY');
  static const String chatgpt = String.fromEnvironment('OPENAI_API_KEY');

  static const String geminiModel =
      String.fromEnvironment('GEMINI_MODEL', defaultValue: 'gemini-1.5-flash');
  static const String grokModel = String.fromEnvironment(
    'GROK_MODEL',
    defaultValue: 'llama-3.3-70b-versatile',
  );
  static const String chatgptModel =
      String.fromEnvironment('OPENAI_MODEL', defaultValue: 'gpt-4o-mini');
}
