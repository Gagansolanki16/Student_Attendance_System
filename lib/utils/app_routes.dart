import 'package:flutter/material.dart';

// Import your two 'home' screens
import 'package:flutter_project/screens/home_screen.dart'; // This is your Teacher Dashboard
import 'package:flutter_project/screens/student_dashboard_screen.dart'; // This is your Student Dashboard

import 'package:flutter_project/screens/login_screen.dart';
import 'package:flutter_project/screens/onboarding_screen.dart';
import 'package:flutter_project/screens/signup_screen.dart';

class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';

  // 1. REMOVE the old 'home'
  // static const String home = '/home';

  // 2. ADD the two new 'home' routes
  static const String teacherHome = '/teacher-home'; // For HomeScreen
  static const String studentHome = '/student-home'; // For StudentDashboardScreen

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      onboarding: (context) => const OnboardingScreen(),
      login: (context) => const LoginScreen(),
      signup: (context) => const SignupScreen(),

      // 3. REMOVE the old 'home' route
      // home: (context) => const HomeScreen(),

      // 4. ADD the new routes mapped to the correct screens
      teacherHome: (context) => const HomeScreen(), // teacherHome -> HomeScreen
      studentHome: (context) => const StudentDashboardScreen(), // studentHome -> StudentDashboardScreen
    };
  }
}