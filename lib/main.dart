import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/constants/app_colors.dart';
import 'core/localization/language_controller.dart';
import 'core/router/app_router.dart';
import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'screens/login/create_new_password_screen.dart';
import 'screens/login/login_screen.dart';
import 'screens/shell/main_shell_screen.dart';
import 'services/firebase_service.dart';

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

  // Load saved driver language ('en' or 'ms') and initialize Firebase
  await LanguageController.instance.loadSavedLanguage();
  await FirebaseService.initialize();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.surfaceCard,
      systemNavigationBarIconBrightness: Brightness.dark,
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
  final LanguageController _languageController = LanguageController.instance;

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
    return LanguageScope(
      controller: _languageController,
      child: AppStateScope(
        notifier: _appState,
        child: ListenableBuilder(
          listenable: Listenable.merge([_appState, _languageController]),
          builder: (context, _) {
            return MaterialApp(
              title: tr('app_title'),
              debugShowCheckedModeBanner: false,
              locale: _languageController.locale,
              theme: AppTheme.lightTheme,
              scrollBehavior: const ObpAppScrollBehavior(),
              onGenerateRoute: AppRouter.onGenerateRoute,
              home: _buildAuthGate(),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAuthGate() {
    if (_appState.isInitializingAuth) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                color: AppColors.brandRed,
              ),
              const SizedBox(height: 12.0),
              Text(
                tr('checking_session'),
                style: const TextStyle(
                  color: AppColors.textOnCanvas,
                  fontSize: 14.0,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_appState.isAuthenticated) {
      if (_appState.mustChangePassword) {
        return const CreateNewPasswordScreen();
      }
      return const MainShellScreen();
    }

    return const LoginScreen();
  }
}
