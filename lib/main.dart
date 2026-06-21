import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'storage_service.dart';
import 'providers.dart';
import 'screens/auth_screen.dart';
import 'screens/responsive_layout.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize offline storage service
  final storage = StorageService();
  await storage.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => StudyProvider()),
      ],
      child: const StudyTrackerApp(),
    ),
  );
}

class StudyTrackerApp extends StatelessWidget {
  const StudyTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    // Premium Color Schemes (Indigo-centric, Material 3)
    final lightColorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6366F1), // Indigo
      brightness: Brightness.light,
      primary: const Color(0xFF6366F1),
      secondary: const Color(0xFF3B82F6), // Royal Blue
      tertiary: const Color(0xFF14B8A6), // Teal
      surface: const Color(0xFFFFFFFF),
      error: const Color(0xFFEF4444),
    );

    final darkColorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF818CF8), // Slate Indigo
      brightness: Brightness.dark,
      primary: const Color(0xFF818CF8),
      secondary: const Color(0xFF60A5FA), // Sky Blue
      tertiary: const Color(0xFF2DD4BF), // Mint
      surface: const Color(0xFF1E293B), // Slate Grey
      error: const Color(0xFFF87171),
    );

    return MaterialApp(
      title: 'Study Tracker',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightColorScheme,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC), // Slate 50
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: EdgeInsets.zero,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        fontFamily: 'Inter',
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkColorScheme,
        scaffoldBackgroundColor: const Color(0xFF0F172A), // Slate 900
        cardTheme: CardThemeData(
          color: const Color(0xFF1E293B), // Slate 800
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: EdgeInsets.zero,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        fontFamily: 'Inter',
      ),
      home: const AppLoader(),
    );
  }
}

class AppLoader extends StatelessWidget {
  const AppLoader({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'Loading study workspace...',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              )
            ],
          ),
        ),
      );
    }

    if (!authProvider.isAuthenticated) {
      return const AuthScreen();
    }

    // Auto load data for the newly authenticated user
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);
    studyProvider.loadData(authProvider.currentUser!.email);

    return const ResponsiveLayout();
  }
}
