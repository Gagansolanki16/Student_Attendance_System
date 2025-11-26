import 'package:flutter/material.dart';
import 'package:flutter_project/utils/app_routes.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Image.asset('assets/images/onboard_image.png', height: 250),
            const SizedBox(height: 40),
            const Text(
              'Attendance System',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold , color: Color.fromARGB(255, 4, 52, 18)),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40.0),
              child: Text(
                'Attendance system will analyze the students attendance with the data that is already collected.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: const Color.fromARGB(255, 23, 117, 51)),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Align(
                alignment: Alignment.bottomRight,
                child: FloatingActionButton(
                  onPressed: () => Navigator.of(context).pushReplacementNamed(AppRoutes.signup),
                  backgroundColor: Colors.blue,
                  child: const Icon(Icons.arrow_forward_ios, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}