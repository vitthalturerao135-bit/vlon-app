import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:vlon/screens/splash_screen.dart';

// NOTE: removed the unused imports `firebase_auth` and `seed_data.dart`.
// If you still run seed_data somewhere, keep that import and call it here.

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyA4EHvJnjjUAjOG9vN0UPIG0jelJJUMoZ0",
      appId: "1:501867177433:android:a89794e36246ed0929a5c8",
      messagingSenderId: "501867177433",
      projectId: "vlon-2732a",
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SplashScreen(),
    );
  }
}