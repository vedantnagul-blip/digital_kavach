import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:hive/hive.dart';

import '../../core/errors/kavach_exception.dart';
import '../../core/utils/app_logger.dart';
import '../../data/local/hive_boxes.dart';
import '../../data/local/user_prefs.dart';
import '../../data/rules/rule_engine.dart';
import '../../data/rules/score_aggregator.dart';
import '../sentinel/feed/feed_controller.dart';
import 'dev_harness_screen.dart';
import 'models/qr_payload.dart';
import 'models/verdict.dart';

final Provider<ScannerService> scannerServiceProvider =
Provider<ScannerService>((Ref ref) {
  return ScannerService(
    ref.watch(userPrefsProvider),
    ref,
  );
});

class ScannerService {
  ScannerService(this._prefs, this._ref);

  final UserPrefs _prefs;
  final Ref _ref;

  /// Extract text using Google ML Kit.
  ///
  /// Tries Devanagari first, then Latin if no text was found.
  Future<String> extractTextFromImage(String imagePath) async {
    final File file = File(imagePath);

    if (!await file.exists()) {
      AppLogger.e('OCR: File does not exist at $imagePath');
      return '';
    }

    final InputImage inputImage = InputImage.fromFilePath(imagePath);
    String extracted = '';

    TextRecognizer? recognizer;

    // Attempt 1: Devanagari.
    try {
      recognizer = TextRecognizer(
        script: TextRecognitionScript.devanagiri,
      );

      final RecognizedText recognized =
      await recognizer.processImage(inputImage);

      extracted = recognized.text.trim();
    } catch (e) {
      AppLogger.w('Devanagari OCR attempt failed: $e');
    } finally {
      await recognizer?.close();
    }

    // Attempt 2: Latin.
    if (extracted.isEmpty) {
      try {
        recognizer = TextRecognizer(
          script: TextRecognitionScript.latin,
        );

        final RecognizedText recognized =
        await recognizer.processImage(inputImage);

        extracted = recognized.text.trim();
      } catch (e) {
        AppLogger.w('Latin OCR fallback failed: $e');
      } finally {
        await recognizer?.close();
      }
    }

    return extracted;
  }

  /// Scan text using the existing local rule engine.
  Future<Verdict> scanText(
      String text, {
        ScanSource source = ScanSource.paste,
        String? senderTitle,
        Map<String, String>? upiParams,
      }) async {
    final RuleEngine engine = await _ref.read(ruleEngineProvider.future);
    final String lang = _prefs.langCode ?? 'en';

    final Tier1Result tier1 = engine.run(
      ScanInput(
        text: text,
        source: source,
        senderTitle: senderTitle,
        upiParams: upiParams,
        langCode: lang,
      ),
    );

    final Verdict verdict = VerdictBuild.fromTier1(
      hits: tier1.hits,
      score: tier1.score,
      level: tier1.level,
      langCode: lang,
    );

    // Save the scan to the Activity Feed.
    try {
      if (Hive.isBoxOpen(HiveBoxes.feed)) {
        final Box<dynamic> feedBox = Hive.box<dynamic>(HiveBoxes.feed);

        final String entryId =
        DateTime.now().millisecondsSinceEpoch.toString();

        final FeedEntry entry = FeedEntry(
          id: entryId,
          ts: DateTime.now(),
          source: source.name,
          level: verdict.verdict.wire,
          score: verdict.riskScore,
          pattern: verdict.patternMatched,
          provider: verdict.provider.provider.name,
          titleMeta: senderTitle ??
              (source == ScanSource.qr
                  ? 'QR Scan'
                  : (source == ScanSource.shareImage
                  ? 'Image Scan'
                  : 'Text Scan')),
        );

        await feedBox.put(
          entryId,
          jsonEncode(entry.toJson()),
        );
      }
    } catch (e) {
      AppLogger.w('ScannerService: feed record failed: $e');
    }

    return verdict;
  }

  /// Extract image text with ML Kit, then scan it using local rules.
  Future<({String extractedText, Verdict result})> scanImage(
      String imagePath,
      ) async {
    final String text = await extractTextFromImage(imagePath);

    if (text.trim().isEmpty) {
      throw const ValidationException(
        'No text could be extracted from the image. '
            'Please use a clearer image or enter the text manually.',
      );
    }

    final Verdict result = await scanText(
      text,
      source: ScanSource.shareImage,
    );

    return (
    extractedText: text,
    result: result,
    );
  }

  /// Scan QR code content using local rules.
  Future<({UpiQrPayload payload, Verdict result})> scanQrCode(
      String rawQr,
      ) async {
    final UpiQrPayload payload = UpiQrPayload.parse(rawQr);

    final String textToScan = payload.isUpi
        ? 'UPI QR Payee: ${payload.payeeName ?? ''} '
        'VPA: ${payload.payeeVpa ?? ''} '
        'Note: ${payload.transactionNote ?? ''}'
        : rawQr;

    final Verdict result = await scanText(
      textToScan,
      source: ScanSource.qr,
      upiParams: payload.toRuleParams(),
    );

    return (
    payload: payload,
    result: result,
    );
  }
}