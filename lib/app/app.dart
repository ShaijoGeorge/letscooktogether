import 'package:material_ui/material_ui.dart';

import '../screens/splash_screen.dart';
import 'app_theme.dart';

typedef FocusClockApp = NiyataApp;

/// Root MaterialApp configuration for Niyata.
class NiyataApp extends StatelessWidget {
  const NiyataApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Niyata',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.themeData,
      home: const SplashScreen(),
    );
  }
}

