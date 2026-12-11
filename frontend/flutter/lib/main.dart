import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_api.dart';
import 'widgets/community_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthApi.restoreSession();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Community Service',
      builder: (context, child) =>
          CommunityBackground(child: child ?? const SizedBox.shrink()),
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF00D878),
        colorScheme: ColorScheme.fromSeed(
          brightness: Brightness.dark,
          seedColor: const Color(0xFF00D878),
          surface: const Color(0xFF0D1711),
        ),
        useMaterial3: true,
        textTheme: GoogleFonts.poppinsTextTheme(
          ThemeData(brightness: Brightness.dark).textTheme,
        ),
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF07100B),
          foregroundColor: Colors.white,
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF101D15),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF294333)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF294333)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF00D878), width: 1.5),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xF20C1710),
          elevation: 4,
          shadowColor: const Color(0x5500D878),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF203A29)),
          ),
        ),
        dividerColor: const Color(0xFF203A29),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF14241A),
          contentTextStyle: TextStyle(color: Color(0xFFEAF7EF)),
        ),
      ),
      home: AuthApi.accessToken == null
          ? const LoginScreen()
          : HomeScreen(user: AuthApi.currentUser ?? const {}),
    );
  }
}
