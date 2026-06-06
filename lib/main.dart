import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/intro_screen.dart';
import 'screens/main_dashboard.dart';
import 'services/auth_service.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MadrassaApp());
}

class MadrassaApp extends StatelessWidget {
  const MadrassaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthService authService = AuthService();
    
    return MaterialApp(
      title: 'Madrassa App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: StreamBuilder(
        stream: authService.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          
          if (snapshot.hasData) {
            // User is logged in
            return const MainDashboard();
          } else {
            // User is not logged in
            return const IntroScreen();
          }
        },
      ),
    );
  }
}
