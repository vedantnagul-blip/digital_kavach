import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/kavach_button.dart';
import '../../../core/widgets/kavach_scaffold.dart';
import 'scam_bait_generator.dart';

/// Displays a locally generated template reply.
class ScamBaitDialog extends StatefulWidget {
  const ScamBaitDialog({
    required this.scamText,
    super.key,
  });

  final String scamText;

  @override
  State<ScamBaitDialog> createState() => _ScamBaitDialogState();
}

class _ScamBaitDialogState extends State<ScamBaitDialog> {
  String? _baitReply;
  String? _error;

  @override
  void initState() {
    super.initState();
    _generateBaitReply();
  }

  /// Uses the existing local template generator. No AI model is called.
  void _generateBaitReply() {
    try {
      final String reply =
      ScamBaitGenerator.generateBaitReply(widget.scamText);

      setState(() {
        _baitReply = reply;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _baitReply = null;
        _error = 'Could not generate a template reply.';
      });
    }
  }

  Future<void> _copyToClipboard() async {
    final String? reply = _baitReply;

    if (reply == null || reply.isEmpty) return;

    try {
      await Clipboard.setData(
        ClipboardData(text: reply),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reply copied to clipboard.'),
          backgroundColor: AppColors.safe,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not copy the reply.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return KavachScaffold(
      title: const Text('🎣 ScamBaiter - Ramesh Kaka Mode'),
      actions: <Widget>[
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _generateBaitReply,
          tooltip: 'Generate another reply',
        ),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.l16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Card(
              elevation: 0,
              color: AppColors.lightSurfaceVariant,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.m12),
                child: Text(
                  'This feature creates a reply from local templates. '
                      'It does not use an AI model.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.l16),

            Text(
              'Original Message:',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.m12),
                child: SelectableText(
                  widget.scamText,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.l16),

            if (_error != null) ...<Widget>[
              Card(
                color: AppColors.dangerContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.m12),
                  child: Text(
                    _error!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.l16),
            ],

            if (_baitReply != null) ...<Widget>[
              Text(
                '🎣 Template Reply:',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.s8),
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.m12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SelectableText(
                        _baitReply!,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: AppColors.primary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.m12),
                      const Divider(),
                      const SizedBox(height: AppSpacing.s8),
                      KavachButton(
                        label: '📋 Copy Reply',
                        icon: Icons.copy,
                        onPressed: _copyToClipboard,
                        expand: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.l16),
              Text(
                'For your safety, avoid engaging with suspected scammers. '
                    'Do not share personal information, OTPs or payment details. '
                    'You can report cyber fraud to 1930.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.warning,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}