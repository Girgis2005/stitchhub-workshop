import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'config/theme.dart';
import 'services/api_service.dart';
import 'services/lang_service.dart';
import 'services/theme_service.dart';
import 'services/offline_service.dart';
import 'services/notification_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize push notifications
  await NotificationService.initialize();

  // Use bundled fonts first, fallback to Google Fonts API
  GoogleFonts.config.allowRuntimeFetching = true;
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LangService()),
        ChangeNotifierProvider(create: (_) => ThemeService()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();
    final themeSvc = context.watch<ThemeService>();

    // Sync static colors so all screens use the dynamic theme
    AppTheme.primary = themeSvc.primaryColor;
    AppTheme.primaryDark = themeSvc.primaryDark;
    final isDark = themeSvc.themeMode == ThemeMode.dark ||
        (themeSvc.themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    AppTheme.textDark = isDark ? Colors.white : const Color(0xFF0f172a);
    AppTheme.textLight = isDark ? const Color(0xFFe2e8f0) : const Color(0xFF475569);

    return MaterialApp(
      title: 'StitchHub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(
        isArabic: lang.isAr,
        color: themeSvc.primaryColor,
        colorDark: themeSvc.primaryDark,
      ),
      darkTheme: AppTheme.darkTheme(
        isArabic: lang.isAr,
        color: themeSvc.primaryColor,
        colorDark: themeSvc.primaryDark,
      ),
      themeMode: themeSvc.themeMode,
      locale: lang.isAr ? const Locale('ar') : const Locale('en'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final token = await ApiService.getToken();

    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      try {
        final data = await ApiService.getProfile();
        if (!mounted) return;
        if (data['user'] != null) {
          Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const HomeScreen()));
          return;
        }
      } catch (_) {
        // If offline but we have a cached profile, go to home screen
        try {
          final cached = await OfflineService.getCachedProfile();
          if (!mounted) return;
          if (cached != null && cached['user'] != null) {
            Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const HomeScreen()));
            return;
          }
        } catch (_) {}
      }
    }

    if (!mounted) return;
    Navigator.pushReplacement(context,
      MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final themeSvc = context.watch<ThemeService>();
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: themeSvc.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Center(child: Text('👥', style: TextStyle(fontSize: 36))),
            ),
            const SizedBox(height: 16),
            const Text('StitchHub', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
