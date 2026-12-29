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

class _MainShellState extends State<_MainShell> {
  @override
  void initState() {
    super.initState();
    widget.appState.addListener(_onStateChange);
  }

  @override
  void dispose() {
    widget.appState.removeListener(_onStateChange);
    super.dispose();
  }

  void _onStateChange() {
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
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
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
