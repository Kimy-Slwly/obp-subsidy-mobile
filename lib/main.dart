import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/constants/app_colors.dart';
import 'core/router/app_router.dart';
import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'screens/login/login_screen.dart';
import 'screens/shell/main_shell_screen.dart';
import 'services/firebase_service.dart';
import 'widgets/glass_card.dart';

class ObpAppScrollBehavior extends MaterialScrollBehavior {
  const ObpAppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with DefaultFirebaseOptions.currentPlatform
  await FirebaseService.initialize();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const ObpSubsidyApp());
}

class ObpSubsidyApp extends StatefulWidget {
  const ObpSubsidyApp({super.key});

  @override
  State<ObpSubsidyApp> createState() => _ObpSubsidyAppState();
}

class _ObpSubsidyAppState extends State<ObpSubsidyApp> {
  late final AppState _appState;

  @override
  void initState() {
    super.initState();
    _appState = AppState();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      notifier: _appState,
      child: ListenableBuilder(
        listenable: _appState,
        builder: (context, _) {
          return MaterialApp(
            title: 'OBP Driver Hub',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            scrollBehavior: const ObpAppScrollBehavior(),
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: _buildAuthGate(),
          );
        },
      ),
    );
  }

  Widget _buildAuthGate() {
    if (_appState.isInitializingAuth) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: AmbientGlassBackground(
          child: Center(
            child: CircularProgressIndicator(
              color: AppColors.crimsonStart,
            ),
          ),
        ),
      );
    }

    if (_appState.isAuthenticated) {
      return const MainShellScreen();
    }

    return const LoginScreen();
  }
}
