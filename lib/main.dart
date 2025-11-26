import 'package:flutter/foundation.dart';
import 'package:flutter_project/firebase_options.dart'; // Make sure this path is correct
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:flutter_project/services/auth_service.dart';
import 'package:flutter_project/screens/splash_screen.dart';
import 'package:flutter_project/utils/app_routes.dart';

// 1. Import your new ThemeProvider
import 'package:flutter_project/providers/theme_provider.dart'; // Adjust path if needed

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Correct Firebase Initialization for all platforms
  await Firebase.initializeApp(
    options:  kIsWeb ? firebaseOptions : null,
  );

  runApp(
    // 3. Use MultiProvider to handle all your app's providers
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AuthService()),
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 4. Consume the ThemeProvider to listen for changes
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'Attendance System',
      debugShowCheckedModeBanner: false,

      // --- 5. Add the Theme Configuration ---
      
      // Light theme
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),

      // Dark theme
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),

      // Set the themeMode from the provider
      themeMode: themeProvider.themeMode,

      // ------------------------------------

      home: const SplashScreen(),
      routes: AppRoutes.getRoutes(),
    );
  }
}