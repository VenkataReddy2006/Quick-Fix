import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:device_preview/device_preview.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/local_storage_service.dart';
import 'theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';

late LocalStorageService localStorageService;
final ValueNotifier<ThemeMode> appThemeNotifier = ValueNotifier(
  ThemeMode.light,
);
final ValueNotifier<int> userUpdateNotifier = ValueNotifier(0);
final ValueNotifier<String?> bookingFilterNotifier = ValueNotifier<String?>(
  null,
);
final ValueNotifier<String?> locationNotifier = ValueNotifier<String?>(null);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  localStorageService = await LocalStorageService.init();

  final user = localStorageService.getUser();
  if (user != null) {
    var loc = user.location;
    if (loc == null || loc.isEmpty) {
      loc = localStorageService.getPersistentLocation(user.email);
    }
    debugPrint('--- App Startup User Location: $loc');
    locationNotifier.value = loc;
  }
  // Ignore saved theme for Rapido Light-only mode
  appThemeNotifier.value = ThemeMode.light;
  runApp(
    DevicePreview(
      enabled: true,
      builder: (context) => const QuickFixApp(),
    ),
  );
}

class QuickFixApp extends StatelessWidget {
  const QuickFixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      title: 'QuickFix',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      home: const SplashScreen(),
    );
  }
}
