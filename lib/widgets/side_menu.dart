import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_project/screens/login_screen.dart';
import 'package:flutter_project/screens/settings_screen.dart';
import 'package:flutter_project/screens/profile_screen.dart'; 
import 'package:flutter_project/screens/home_screen.dart'; // Teacher Dashboard
import 'package:flutter_project/screens/student_dashboard_screen.dart'; 
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_project/services/auth_service.dart';
import 'package:provider/provider.dart';

class SideMenu extends StatelessWidget {
  const SideMenu({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // This StreamBuilder ensures 'user' is ready and avoids crashes
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        
        // 1. While waiting or if no user, show a safe, logged-out menu
        if (!snapshot.hasData || snapshot.data == null) {
          return Drawer(
            child: Column(
              children: [
                const UserAccountsDrawerHeader(
                  accountName: Text("Not Logged In"),
                  accountEmail: null,
                  decoration: BoxDecoration(color: Color(0xFF0055D3)),
                  currentAccountPicture: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, color: Color(0xFF0055D3)),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.login),
                  title: const Text("Login"),
                  onTap: () {
                    // This is safe, no 'await'
                    _goToLogin(context);
                  },
                ),
              ],
            ),
          );
        }

        // 2. User is loaded and ready
        final User user = snapshot.data!;

        // 3. Build the full menu
        return Drawer(
          child: Column(
            children: [
              const UserAccountsDrawerHeader(
                accountName: Text(
                  "Welcome To Attendance System",
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
                accountEmail: null,
                decoration: BoxDecoration(
                  color: Color(0xFF0055D3), 
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, color: Color(0xFF0055D3)),
                ),
              ),

              //
              // vvv THIS IS THE FIXED "ATTENDANCE SYSTEM" BUTTON vvv
              //
              ListTile(
                leading: const Icon(Icons.home),
                title: const Text("Attendance System"),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async { 
                  
                  // 1. Save the Navigator BEFORE any 'await'
                  final navigator = Navigator.of(context);
                  
                  navigator.pop(); // Close drawer

                  try {
                    DocumentSnapshot userDoc = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid) // user is safe from StreamBuilder
                        .get();
                    
                    // 2. Use the SAVED navigator. This is now safe.
                    if (userDoc.exists) {
                      String role = userDoc.get('role');
                      if (role.toLowerCase() == 'teacher') {
                        navigator.pushReplacement(
                          MaterialPageRoute(builder: (context) => const HomeScreen()),
                        );
                      } else {
                        navigator.pushReplacement(
                          MaterialPageRoute(builder: (context) => const StudentDashboardScreen()),
                        );
                      }
                    } else {
                      _logout(context);
                    }
                  } catch (e) {
                      _logout(context);
                  }
                },
              ),
              
              // "Profile" button
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text("Profile"),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context); 
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const ProfileScreen()),
                  );
                },
              ),
              
              // "Settings" button (This one works because it has no 'await')
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text("Settings"),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SettingsScreen()),
                  );
                },
              ),

              const Spacer(), 

              // "Logout" button
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text("Logout"),
                onTap: () {
                  _logout(context);
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  //
  // vvv THIS IS THE FIXED "LOGOUT" FUNCTION vvv
  //
  void _logout(BuildContext context) async {
    // 1. Get the Auth service and Navigator BEFORE the 'await'
    final auth = Provider.of<AuthService>(context, listen: false);
    final navigator = Navigator.of(context);

    // 2. Do the async work (the 'await')
    await auth.signOut();

    // 3. Use the SAVED navigator. This is now safe.
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  // This function is safe, no 'await'
  void _goToLogin(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }
}