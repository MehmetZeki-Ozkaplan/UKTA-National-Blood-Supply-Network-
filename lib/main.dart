import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:sifa_donor/screens/splash_screen.dart';
import 'package:sifa_donor/core/theme/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Flutter widget binding initialization
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with platform-specific options
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Hide system UI (navigation bar included)
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
    overlays: [],
  );

  runApp(const SifaApp());
}

class SifaApp extends StatelessWidget {
  const SifaApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ŞİFA - Kan Bağışı Platformu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
