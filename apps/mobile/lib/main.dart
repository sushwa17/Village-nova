import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_theme.dart';
import 'package:villagenova/features/auth/presentation/screens/welcome_screen.dart';
import 'package:villagenova/features/auth/presentation/screens/phone_auth_screen.dart';
import 'package:villagenova/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:villagenova/features/home/presentation/screens/home_screen.dart';
import 'package:villagenova/features/ask/presentation/screens/ask_screen.dart';
import 'package:villagenova/features/space/presentation/screens/my_space_screen.dart';
import 'package:villagenova/features/space/presentation/screens/leaf_doctor_screen.dart';
import 'package:villagenova/features/village/presentation/screens/my_village_screen.dart';
import 'package:villagenova/features/schemes/presentation/screens/schemes_screen.dart';
import 'package:villagenova/features/schemes/presentation/screens/scheme_tracker_screen.dart';
import 'package:villagenova/features/profile/presentation/screens/account_screen.dart';
import 'package:villagenova/providers/auth_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: VillageNovaApp(),
    ),
  );
}

class VillageNovaApp extends ConsumerStatefulWidget {
  const VillageNovaApp({super.key});

  @override
  ConsumerState<VillageNovaApp> createState() => _VillageNovaAppState();
}

class _VillageNovaAppState extends ConsumerState<VillageNovaApp> {
  // Navigation flow: welcome -> phone_auth -> onboarding (optional) -> home
  String _currentScreen = 'welcome';

  @override
  void initState() {
    super.initState();
    final initialAuth = ref.read(authProvider);
    if (initialAuth.status == AuthStatus.authenticated &&
        initialAuth.resident != null) {
      _currentScreen = 'home';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Automatically open personalized Home when a returning member's session restores,
    // and return to Welcome when signed out.
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.status != AuthStatus.authenticated &&
          next.status == AuthStatus.authenticated &&
          next.resident != null &&
          _currentScreen == 'welcome') {
        setState(() => _currentScreen = 'home');
      } else if (next.status == AuthStatus.unauthenticated &&
          _currentScreen == 'home') {
        setState(() => _currentScreen = 'welcome');
      }
    });

    return MaterialApp(
      title: 'VillageNova',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Navigator(
        pages: [
          if (_currentScreen == 'welcome')
            MaterialPage(
              key: const ValueKey('welcome'),
              child: WelcomeScreen(
                onGetStarted: () => setState(() => _currentScreen = 'phone_auth'),
              ),
            ),
          if (_currentScreen == 'phone_auth')
            MaterialPage(
              key: const ValueKey('phone_auth'),
              child: PhoneAuthScreen(
                onAuthSuccess: () => setState(() => _currentScreen = 'onboarding'),
                onDirectHome: () => setState(() => _currentScreen = 'home'),
              ),
            ),
          if (_currentScreen == 'onboarding')
            MaterialPage(
              key: const ValueKey('onboarding'),
              child: OnboardingScreen(
                onOnboardingComplete: () => setState(() => _currentScreen = 'home'),
              ),
            ),
          if (_currentScreen == 'home')
            MaterialPage(
              key: const ValueKey('home'),
              child: Builder(
                builder: (homeContext) => HomeScreen(
                  onOpenAskAI: () => Navigator.of(homeContext).push(
                    MaterialPageRoute(builder: (_) => const AskVillageNovaScreen()),
                  ),
                  onOpenLeafDoctor: () => Navigator.of(homeContext).push(
                    MaterialPageRoute(builder: (_) => const LeafDoctorScreen()),
                  ),
                  onOpenMySpace: () => Navigator.of(homeContext).push(
                    MaterialPageRoute(builder: (_) => const MySpaceScreen(initialTab: 0)),
                  ),
                  onOpenLivestock: () => Navigator.of(homeContext).push(
                    MaterialPageRoute(builder: (_) => const MySpaceScreen(initialTab: 1)),
                  ),
                  onOpenEducation: () => Navigator.of(homeContext).push(
                    MaterialPageRoute(builder: (_) => const MySpaceScreen(initialTab: 2)),
                  ),
                  onOpenVillage: () => Navigator.of(homeContext).push(
                    MaterialPageRoute(builder: (_) => const MyVillageScreen()),
                  ),
                  onOpenSchemes: () => Navigator.of(homeContext).push(
                    MaterialPageRoute(builder: (_) => const SchemesScreen()),
                  ),
                  onOpenNotifications: () => Navigator.of(homeContext).push(
                    MaterialPageRoute(builder: (_) => const SchemeTrackerScreen(initialTab: 1)),
                  ),
                  onOpenAccount: () => Navigator.of(homeContext).push(
                    MaterialPageRoute(
                      builder: (_) => AccountScreen(
                        onSignedOut: () => setState(() => _currentScreen = 'welcome'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
        onDidRemovePage: (page) {
          if (page.key == const ValueKey('phone_auth') &&
              _currentScreen == 'phone_auth') {
            setState(() => _currentScreen = 'welcome');
          } else if (page.key == const ValueKey('onboarding') &&
              _currentScreen == 'onboarding') {
            setState(() => _currentScreen = 'phone_auth');
          }
        },
      ),
    );
  }
}
