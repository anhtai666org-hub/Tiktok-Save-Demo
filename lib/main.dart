import 'package:downloader_app/models/History.dart';
import 'package:downloader_app/screens/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:hive_flutter/adapters.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(HistoryAdapter());
  await Hive.openBox('historyBox');
  await Hive.openBox('chatHistoryBox');
  await Hive.openBox('guestTransferBox');
  await Hive.openBox('appMetaBox');
  try {
    await SupabaseService.initialize();
    await SupabaseService.ensureGuestSession();
    await SupabaseService.completePendingGuestTransfer();
  } catch (_) {}
  await SupabaseService.clearExpiredGuestLocalData();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF365D);
    final colors = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: accent,
      secondary: const Color(0xFFFF8295),
      surface: const Color(0xFF171A22),
      error: const Color(0xFFFF667A),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LoadTik',
      themeMode: ThemeMode.dark,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: colors,
        fontFamily: GoogleFonts.outfit().fontFamily,
        scaffoldBackgroundColor: const Color(0xFF090A0F),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF090A0F),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF141720),
          indicatorColor: accent.withOpacity(.16),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF10131B),
          hintStyle: TextStyle(color: Colors.white.withOpacity(.38)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Color(0xFF303542)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Color(0xFF303542)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: accent, width: 1.4),
          ),
        ),
      ),
      home: const MainScreen(),
    );
  }
}
