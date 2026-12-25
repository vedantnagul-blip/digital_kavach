import 'dart:io';

import 'package:digital_kavach/features/scanner/models/qr_guard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/kavach_button.dart';
import '../../core/widgets/kavach_scaffold.dart';
import '../../data/rules/score_aggregator.dart';
import 'models/qr_payload.dart';
import 'models/verdict.dart';
import 'verdict_card.dart';
import 'verdict_ui_state.dart';

class ScanResultScreen extends ConsumerWidget {
  const ScanResultScreen({
    required this.scanResult,
    this.inputText,
    this.imagePath,
    this.qrPayload,
    super.key,
  });

  final Verdict scanResult;
  final String? inputText;
  final String? imagePath;
  final UpiQrPayload? qrPayload;

  void _shareResult() {
    final String verdictStr = scanResult.verdict.wire;

    final String text =
        '🛡️ Digital Kavach Scan Verdict: '
        '$verdictStr (${scanResult.riskScore}/100)\n\n'
        'Explanation: ${scanResult.explanationNative}\n\n'
        'Stay safe from scams!';

    Share.share(text);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocale locale = ref.watch(localeProvider);

    final String screenTitle = <String, String>{
      'en': 'Scan Verdict',
      'hi': 'जाँच परिणाम',
      'mr': 'तपासणी निकाल',
      'ta': 'ஸ்கேன் முடிவு',
      'te': 'స్కాన్ ఫలితం',
      'bn': 'স্ক্যান ফলাফল',
      'gu': 'સ્કેન પરિણામ',
      'kn': 'ಸ್ಕ್ಯಾನ್ ಫಲಿತಾಂಶ',
      'ml': 'സ്കാൻ ഫലം',
      'pa': 'ਸਕੈਨ ਨਤੀਜਾ',
    }[locale.code] ??
        'Scan Verdict';

    return KavachScaffold(
      title: Text(screenTitle),
      scrollable: true,
      actions: <Widget>[
        IconButton(
          icon: const Icon(Icons.share_rounded),
          tooltip: 'Share Verdict',
          onPressed: _shareResult,
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (qrPayload != null && qrPayload!.isUpi)
            QrGuardCard(payload: qrPayload!),

          VerdictCard(
            state: VerdictTier1Only(scanResult),
          ),

          const SizedBox(height: AppSpacing.l16),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: AppRadius.rM,
              border: Border.all(
                color: theme.colorScheme.outlineVariant,
              ),
            ),
            child: Text(
              'This result is based on local scam-detection rules. '
                  'A low score does not guarantee that the content is safe.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.xxl24),
          _buildInputPreview(theme),
          const SizedBox(height: AppSpacing.l16),

          KavachButton(
            label: 'Done / Back to Home',
            variant: KavachButtonVariant.outlined,
            expand: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildInputPreview(ThemeData theme) {
    return ExpansionTile(
      title: Text(
        'View Scanned Content',
        style: theme.textTheme.titleSmall,
      ),
      leading: const Icon(Icons.find_in_page_rounded),
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: AppRadius.rM,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (imagePath != null) ...<Widget>[
                ClipRRect(
                  borderRadius: AppRadius.rM,
                  child: Image.file(
                    File(imagePath!),
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (inputText != null && inputText!.isNotEmpty)
                SelectableText(
                  inputText!,
                  style: theme.textTheme.bodyMedium,
                ),
            ],
          ),
        ),
      ],
    );
  }
}