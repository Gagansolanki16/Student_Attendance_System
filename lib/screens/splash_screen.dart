import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_project/services/auth_service.dart';
import 'package:flutter_project/utils/app_routes.dart';

// vvv --- ADD THESE TWO IMPORTS --- vvv
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
// ^^^ --- ADD THESE TWO IMPORTS --- ^^^

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAuthAndNavigate());
  }

  // vvv --- THIS ENTIRE FUNCTION IS REPLACED --- vvv
  Future<void> _checkAuthAndNavigate() async {
    await Future.delayed(const Duration(seconds: 3)); // Show splash for 3 seconds
    if (!mounted) return;
    
    final authService = Provider.of<AuthService>(context, listen: false);

    if (authService.isAuthenticated) {
      // User is logged in, now we MUST check their role.
      User? user = FirebaseAuth.instance.currentUser;
      
      if (user != null) {
        try {
          // Get the user's document from Firestore
          DocumentSnapshot userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

          if (userDoc.exists) {
            // Read the role
            String role = userDoc.get('role');
            
            // Navigate based on the role
            if (role == 'Teacher') {
              Navigator.of(context).pushReplacementNamed(AppRoutes.teacherHome);
            } else {
              Navigator.of(context).pushReplacementNamed(AppRoutes.studentHome);
            }
          } else {
            // User is authenticated but has no data? Log them out and go to onboarding.
            await authService.signOut();
            Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
          }
        } catch (e) {
          // In case of any error (e.g., network), log them out.
          await authService.signOut();
          Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
        }
      } else {
        // This shouldn't happen if isAuthenticated is true, but as a fallback:
        Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
      }
    } else {
      // User is not logged in, go to onboarding.
      Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
    }
  }
  // ^^^ --- END OF THE REPLACED FUNCTION --- ^^^

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.amber, width: 8),
              ),
              child: const Icon(Icons.people, color: Colors.green, size: 80),
            ),
            const SizedBox(height: 50),
            const Text(
              'Welcome to Application',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.only(bottom: 40.0),
              child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}