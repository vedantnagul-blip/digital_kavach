import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/detection/python_detection_models.dart';

/// Displays explicit, accessible runtime / unverified / rules-only warnings.
/// Never renders an operational error or `UNVERIFIED` state as SAFE.
class EngineStatusBanner extends StatelessWidget {
  const EngineStatusBanner({
    required this.message,
    this.title,
    this.isError = false,
    this.onRetry,
    super.key,
  });

  final String message;
  final String? title;
  final bool isError;
  final VoidCallback? onRetry;

  factory EngineStatusBanner.fromHealth(EngineHealth health, {VoidCallback? onRetry}) {
    if (!health.isReady) {
      return EngineStatusBanner(
        title: 'Embedded Python engine unavailable',
        message: health.initError ?? 'Using on-device fallback rules until the runtime is enabled.',
        isError: true,
        onRetry: onRetry,
      );
    }
    return EngineStatusBanner(
      title: health.rulesOnlyMode ? 'Rules-only mode active' : 'Rules + local ML active',
      message: health.rulesOnlyMode
          ? 'No verified ML model binaries are provisioned. Heuristic, KB, and rule checks are active.'
          : 'Local rule engine and provisioned model artifacts are active offline.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = isError ? AppColors.warning : AppColors.cardBlue;
    final Color bg = isError ? AppColors.warningContainer : theme.colorScheme.surfaceContainerHighest;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.m12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isError ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (title != null)
                  Text(
                    title!,
                    style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                Text(message, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}
