import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'firebase_options.dart';
import 'screens/home.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  if (DefaultFirebaseOptions.isConfigured) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      firebaseReady = true;
    } catch (e) {
      debugPrint('Firebase init failed: $e');
    }
  }
  await AppState.instance.init(firebaseReady: firebaseReady);
  runApp(const DarulIftaApp());
}

class DarulIftaApp extends StatelessWidget {
  const DarulIftaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'দারুল ইফতা',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomeScreen(),
    );
  }
}
