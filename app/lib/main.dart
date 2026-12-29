import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/state/app_state.dart';
import 'core/theme/obsidian_theme.dart';
import 'core/widgets/obsidian_primitives.dart';
import 'data/repositories/starriq_repository.dart';
import 'features/ai_coach/ai_coach_screen.dart';
import 'features/brawlers/brawlers_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/export_studio/export_studio_screen.dart';
import 'features/news/news_community_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/security/scam_shield_screen.dart';
import 'features/settings_about/settings_about_screen.dart';
import 'features/stats/stats_hub_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = StarrAppState(repository: StarrIqRepository());
  await appState.bootstrap();
  runApp(StarrIqApp(appState: appState));
}

class StarrIqApp extends StatelessWidget {
  const StarrIqApp({super.key, required this.appState});

  final StarrAppState appState;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final isLight = appState.isLightMode;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
            systemNavigationBarColor:
                isLight ? ObsidianColors.lightCanvasDeep : ObsidianColors.canvasDeep,
            systemNavigationBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
          ),
        );

        return MaterialApp(
          title: 'StarrIQ',
          debugShowCheckedModeBanner: false,
          locale: appState.locale,
          supportedLocales: const [Locale('fa'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildObsidianTheme(appState.locale, isLight: isLight),
          home: appState.isConnected
              ? _MainShell(appState: appState)
              : OnboardingScreen(appState: appState),
        );
      },
    );
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell({required this.appState});

  final StarrAppState appState;

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.appState.addListener(_onStateChange);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.appState.removeListener(_onStateChange);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.appState.isConnected) {
      widget.appState.refreshAccount(silent: true, bypassCache: true);
    }
  }

  void _onStateChange() {
    final alert = widget.appState.consumePendingProgressAlert();
    if (alert != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final isRtl = widget.appState.isRtl;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 98),
            backgroundColor: ObsidianColors.surfaceElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: ObsidianColors.champagneGold),
            ),
            content: Row(
              children: [
                const Icon(Icons.workspace_premium_rounded, color: ObsidianColors.champagneGold, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRtl ? alert.titleFa : alert.titleEn,
                        style: const TextStyle(
                          color: ObsidianColors.champagneGold,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                      Text(
                        isRtl ? alert.bodyFa : alert.bodyEn,
                        style: const TextStyle(
                          color: ObsidianColors.textPrimary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: isRtl ? 'مشاهده' : 'View',
              textColor: ObsidianColors.champagneGold,
              onPressed: () => widget.appState.navigateToRoute(alert.route),
            ),
          ),
        );
      });
    }

    final route = widget.appState.consumePendingPushRoute();
    if (route == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final page = switch (route) {
        'stats' => StatsHubScreen(appState: widget.appState),
        'export_studio' => ExportStudioScreen(appState: widget.appState),
        'scam_shield' => ScamShieldScreen(appState: widget.appState),
        _ => null,
      };
      if (page != null) {
        Navigator.of(context).push(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 240),
            reverseTransitionDuration: const Duration(milliseconds: 190),
            pageBuilder: (_, _, _) => page,
            transitionsBuilder: (_, animation, _, child) {
              final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
              return FadeTransition(
                opacity: curved,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.03),
                    end: Offset.zero,
                  ).animate(curved),
                  child: child,
                ),
              );
            },
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appState = widget.appState;
    final screens = [
      DashboardScreen(appState: appState),
      BrawlersScreen(appState: appState),
      AiCoachScreen(appState: appState),
      NewsCommunityScreen(appState: appState),
      SettingsAboutScreen(appState: appState),
    ];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: ObsidianCanvas(
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutQuart,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.985, end: 1.0).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey<int>(appState.activeTab),
                  child: screens[appState.activeTab],
                ),
              ),
            ),
            StarrFloatingDock(
              currentIndex: appState.activeTab,
              onSelect: appState.setTab,
              labels: [
                l10n.navDashboard,
                l10n.navHub,
                l10n.navCoach,
                l10n.navNews,
                l10n.navProfile,
              ],
            ),
          ],
        ),
      ),
    );
  }
}
