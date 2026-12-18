import 'package:material_ui/material_ui.dart';

import '../models/app_preferences.dart';
import '../screens/splash_screen.dart';
import 'app_theme.dart';

typedef FocusClockApp = NiyataApp;

/// Root MaterialApp configuration for Niyata.
class NiyataApp extends StatelessWidget {
  const NiyataApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppFont>(
      valueListenable: AppTheme.appFontNotifier,
      builder: (context, appFont, _) {
        return MaterialApp(
          title: 'Niyata',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildThemeData(appFont),
          home: const SplashScreen(),
        );
      },
    );
  }
}
