import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'aboutpage.dart';
import 'admin_login.dart';
import 'contactpage.dart';
import 'deposit.dart';
import 'history.dart';
import 'home.dart';
import 'login.dart';
import 'matchselection_page.dart';
import 'profile_page.dart';
import 'register.dart';
import 'ticketshistory.dart';
import 'widthdraw.dart';
import 'winnerpage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://fhhxjqnzppwqurpcgmap.supabase.co',
    anonKey: 'sb_publishable_ZxKqJ2xx6ESzkJ9w06K-fA_6WGUYJI_',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EBINGO System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F0F1A),
        primaryColor: const Color(0xFF4E65FF),
        cardColor: const Color(0xFF1E1E2C),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4E65FF),
          secondary: Color(0xFFFFB800),
          surface: Color(0xFF1E1E2C),
        ),
      ),
      initialRoute: '/admin_login',
      routes: {
        '/login': (_) => const LoginPage(),
        '/register': (_) => const RegisterPage(),
        '/home': (_) => const HomePage(),
        '/deposit': (_) => const DepositPage(),
        '/withdraw': (_) => const WithdrawPage(),
        '/history': (_) => const HistoryPage(),
        '/admin_login': (_) => const AdminLoginPage(),
        '/matchselection_page': (_) => const MatchSelectionPage(),
        '/ticketshistory': (_) => const UserTicketHistoryPage(),
        '/profile_page': (_) => const ProfilePage(),
        '/winnerpage': (_) => const WinnerListPage(),
        '/aboutpage': (_) => const AboutPage(),
        '/contactpage': (_) => const ContactPage(),
      },
    );
  }
}