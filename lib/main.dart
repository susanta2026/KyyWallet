import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app_controller.dart';
import 'core/app_theme.dart';
import 'data/database_service.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final controller = AppController(DatabaseService.instance);
  await controller.initialize();
  runApp(KyyWalletApp(controller: controller));
}

class KyyWalletApp extends StatelessWidget {
  const KyyWalletApp({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'KyyWallet',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(dark: false),
          darkTheme: buildAppTheme(dark: true),
          themeMode: controller.isDark ? ThemeMode.dark : ThemeMode.light,
          home: controller.onboardingDone
              ? MainShell(controller: controller)
              : OnboardingScreen(controller: controller),
        );
      },
    );
  }
}
