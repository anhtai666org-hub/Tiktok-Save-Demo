import 'package:downloader_app/models/History.dart';
import 'package:downloader_app/screens/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:hive_flutter/adapters.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(HistoryAdapter());
  }
  await Hive.openBox('historyBox');
  await Hive.openBox('chatHistoryBox');
  await Hive.openBox('guestTransferBox');
  await Hive.openBox('appMetaBox');
  try {
    await SupabaseService.initialize();
  } catch (_) {
    // Keep local app features available if Supabase cannot initialize.
  }
  try {
    await SupabaseService.ensureGuestSession();
    await SupabaseService.completePendingGuestTransfer();
  } catch (_) {
    // Anonymous sign-in may need to be enabled in the Supabase dashboard.
  }
  await SupabaseService.clearExpiredGuestLocalData();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8BFFB0),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF8BFFB0),
      secondary: const Color(0xFF7CE7FF),
      surface: const Color(0xFF14171D),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TIKTOK SAVE - BY:NINA',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: colors,
        fontFamily: GoogleFonts.outfit().fontFamily,
        scaffoldBackgroundColor: const Color(0xFF08090D),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF08090D),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF101217),
          indicatorColor: const Color(0xFF8BFFB0).withOpacity(0.16),
          labelTextStyle: MaterialStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 11,
              fontWeight: states.contains(MaterialState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF0D1015),
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.38)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFF292F38)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFF292F38)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFF8BFFB0), width: 1.3),
          ),
        ),
      ),
      themeMode: ThemeMode.dark,
      home: const MainScreen(),
    );
  }
}
