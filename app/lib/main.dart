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
import 'features/news/news_community_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/settings_about/settings_about_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: ObsidianColors.canvasPrimary,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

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
        return MaterialApp(
          title: 'StarrIQ',
          debugShowCheckedModeBanner: false,
          locale: appState.locale,
          supportedLocales: const [
            Locale('fa'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildObsidianTheme(appState.locale),
          home: appState.isConnected
              ? _MainShell(appState: appState)
              : OnboardingScreen(appState: appState),
        );
      },
    );
  }
}

class _MainShell extends StatelessWidget {
  const _MainShell({required this.appState});

  final StarrAppState appState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
