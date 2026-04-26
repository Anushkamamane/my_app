import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'screens/auth/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyAEDFvjbMFqc83gZ-4qnWdsZ9yAA_62EgY",
      authDomain: "myapp-2c11b.firebaseapp.com",
      projectId: "myapp-2c11b",
      storageBucket: "myapp-2c11b.firebasestorage.app",
      messagingSenderId: "540123851142",
      appId: "1:540123851142:web:cce18dc447b70580ab6407",
      measurementId: "G-PXZMLFJB90",
    ),
  );

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "TNP App",
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
      ),
      home: LoginScreen(),
    );
  }
}