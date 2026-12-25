import 'dart:convert';

import 'package:digital_kavach/core/theme/theme_provider.dart';
import 'package:digital_kavach/features/dev/feature_test_console.dart';
import 'package:digital_kavach/features/family/pairing/pair_qr_screen.dart';
import 'package:digital_kavach/features/family/pairing/scan_pair_screen.dart';
import 'package:digital_kavach/features/sentinel/feed/feed_screen.dart';
import 'package:digital_kavach/features/sentinel/feed/widgets/feed_detail_screen.dart';
import 'package:digital_kavach/features/sentinel/health/health_center_screen.dart';
import 'package:digital_kavach/features/sentinel/sentinel_setup_wizard.dart';
import 'package:digital_kavach/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';

import '../../data/local/hive_boxes.dart';
import '../../data/local/user_prefs.dart';
import '../../features/family/family_screen.dart';
import '../../features/home/home_shell.dart';
import '../../features/onboarding/onboarding_controller.dart';
import '../../features/onboarding/onboarding_host.dart';
import '../../features/recovery/recovery_screen.dart';
import '../../features/scanner/dev_harness_screen.dart';
import '../../features/scanner/models/qr_payload.dart';
import '../../features/scanner/models/verdict.dart';
import '../../features/scanner/scan_result_screen.dart';
import '../../features/scanner/scanner_screen.dart';
import '../../features/sentinel/feed/feed_controller.dart';
import '../l10n/l10n.dart';
import '../widgets/kavach_scaffold.dart';
import '../widgets/loading_view.dart';

class Routes {
  const Routes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String scan = '/scan';
  static const String scanResult = '/scan/result';
  static const String qrResult = '/qr-result';
  static const String feed = '/feed';
  static const String feedDetail = '/feed/detail';
  static const String verdict = '/verdict';
  static const String recovery = '/recovery';
  static const String family = '/family';
  static const String familyPairQr = '/family/pair-qr';
  static const String familyScanPair = '/family/scan-pair';
  static const String settings = '/settings';
  static const String settingsHealth = '/settings/health';

  // Temporarily retained in case another file still references it.
  // No AI route is registered.
  static const String devAi = '/dev/ai';

  static const String devRules = '/dev/rules';
  static const String devTests = '/dev/tests';
}

/// Notifies the router when onboarding state changes.
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(this._ref) {
    _ref.listen<bool>(
      onboardedProvider,
          (_, __) => notifyListeners(),
    );

    _ref.listen<OnboardingState>(
      onboardingControllerProvider,
          (_, __) => notifyListeners(),
    );
  }

  final Ref _ref;
}

final Provider<GoRouter> appRouterProvider =
Provider<GoRouter>((Ref<GoRouter> ref) {
  final UserPrefs prefs = ref.read(userPrefsProvider);

  Future<void>.microtask(() {
    ref.read(onboardedProvider.notifier).state = prefs.isOnboarded;
  });

  final _RouterRefreshNotifier refresh = _RouterRefreshNotifier(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.splash,
    debugLogDiagnostics: false,
    refreshListenable: refresh,
    redirect: (BuildContext context, GoRouterState state) {
      final bool onboarded = ref.read(onboardedProvider);
      final String loc = state.matchedLocation;

      final bool onSplash = loc == Routes.splash;
      final bool onOnboarding = loc.startsWith(Routes.onboarding);

      if (onSplash) {
        return onboarded ? Routes.home : Routes.onboarding;
      }

      if (!onboarded && !onOnboarding) {
        return Routes.onboarding;
      }

      if (onboarded && onOnboarding) {
        return Routes.home;
      }

      return null;
    },
    routes: <RouteBase>[
      // Core routes.
      GoRoute(
        path: Routes.splash,
        builder: (_, __) => const _SplashScreen(),
      ),
      GoRoute(
        path: Routes.onboarding,
        builder: (_, __) => const OnboardingHost(),
      ),
      GoRoute(
        path: Routes.home,
        builder: (_, __) => const HomeShell(),
      ),

      // Manual scanner.
      GoRoute(
        path: Routes.scan,
        builder: (BuildContext context, GoRouterState state) {
          final Map<String, dynamic>? extra =
          state.extra as Map<String, dynamic>?;

          return ScannerScreen(
            initialText: extra?['sharedText'] as String?,
            initialImagePath: extra?['sharedImagePath'] as String?,
          );
        },
      ),

      // Text and image scan result.
      GoRoute(
        path: Routes.scanResult,
        builder: (BuildContext context, GoRouterState state) {
          final Map<String, dynamic> extra =
          state.extra as Map<String, dynamic>;

          return ScanResultScreen(
            scanResult: extra['result'] as Verdict,
            inputText: extra['inputText'] as String?,
            imagePath: extra['imagePath'] as String?,
            qrPayload: extra['qrPayload'] as UpiQrPayload?,
          );
        },
      ),

      // QR scan result.
      GoRoute(
        path: Routes.qrResult,
        builder: (BuildContext context, GoRouterState state) {
          final Map<String, dynamic>? extra =
          state.extra as Map<String, dynamic>?;

          if (extra != null && extra.containsKey('result')) {
            return ScanResultScreen(
              scanResult: extra['result'] as Verdict,
              qrPayload: extra['qrPayload'] as UpiQrPayload?,
            );
          }

          return const ScannerScreen();
        },
      ),

      // Activity feed.
      GoRoute(
        path: Routes.feed,
        builder: (_, __) => const FeedScreen(),
      ),
      GoRoute(
        path: Routes.feedDetail,
        builder: (BuildContext context, GoRouterState state) {
          final FeedEntry? entry = state.extra as FeedEntry?;

          if (entry != null) {
            return FeedDetailScreen(entry: entry);
          }

          return const FeedScreen();
        },
      ),

      // Notification deep link: kavach://verdict?entryId=...
      GoRoute(
        path: Routes.verdict,
        builder: (BuildContext context, GoRouterState state) {
          final String? entryId = state.uri.queryParameters['entryId'];

          if (entryId != null && Hive.isBoxOpen(HiveBoxes.feed)) {
            final dynamic raw =
            Hive.box<dynamic>(HiveBoxes.feed).get(entryId);

            if (raw != null) {
              try {
                final Map<String, dynamic> json =
                jsonDecode(raw as String) as Map<String, dynamic>;

                return FeedDetailScreen(
                  entry: FeedEntry.fromJson(json),
                );
              } catch (_) {
                // Fall back to the feed screen below.
              }
            }
          }

          return const FeedScreen();
        },
      ),

      // Recovery.
      GoRoute(
        path: Routes.recovery,
        builder: (_, __) => const RecoveryScreen(),
      ),

      // Family Shield.
      GoRoute(
        path: Routes.family,
        builder: (_, __) => const FamilyScreen(),
      ),
      GoRoute(
        path: Routes.familyPairQr,
        builder: (BuildContext context, GoRouterState state) {
          final Map<String, dynamic>? extra =
          state.extra as Map<String, dynamic>?;

          return PairQrScreen(
            pairCode: extra?['pairCode'] as String? ?? 'KAVACH',
            familyId: extra?['familyId'] as String? ?? 'family',
            expiresAt: (extra?['expiresAt'] as DateTime?) ??
                DateTime.now().add(const Duration(minutes: 15)),
            onRegenerate: () {},
            onDone: () => context.pop(),
          );
        },
      ),
      GoRoute(
        path: Routes.familyScanPair,
        builder: (BuildContext context, GoRouterState state) {
          return ScanPairScreen(
            onJoin: (famId, code) async => true,
          );
        },
      ),

      // Settings and Sentinel.
      GoRoute(
        path: Routes.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: Routes.settingsHealth,
        builder: (_, __) => const HealthCenterScreen(),
      ),
      GoRoute(
        path: '/sentinel/setup',
        builder: (_, __) => const SentinelSetupWizard(),
      ),

      // Developer tools.
      GoRoute(
        path: Routes.devRules,
        builder: (_, __) => const DevRulesHarnessScreen(),
      ),
      GoRoute(
        path: Routes.devTests,
        builder: (_, __) => const FeatureTestConsole(),
      ),
    ],
  );
});

class _SplashScreen extends ConsumerWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final L10n l10n = ref.watch(l10nProvider);

    return KavachScaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(
              Icons.shield_rounded,
              size: 72,
              color: Color(0xFFE85D04),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.strings.appName,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 24),
            const LoadingView(),
          ],
        ),
      ),
    );
  }
}