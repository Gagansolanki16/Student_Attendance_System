import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_project/providers/theme_provider.dart';

// 1. Import your new screen
import 'package:flutter_project/screens/change_password_screen.dart'; 

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
      ),
      body: ListView(
        children: [
          _buildSectionHeader(context, "Application Settings"),
          ListTile(
            // ... (Theme tile code is unchanged)
            title: const Text("Theme"),
            subtitle: const Text("Change application theme"),
            trailing: Switch(
              value: themeProvider.isDarkMode,
              onChanged: (newValue) {
                themeProvider.toggleTheme(newValue);
              },
            ),
          ),
          _buildSectionHeader(context, "Security"),
          ListTile(
            title: const Text("Change Password"),
            subtitle: const Text("Update your login password"),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // 2. Update this navigation
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ChangePasswordScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ... (_buildSectionHeader helper method is unchanged)
  Widget _buildSectionHeader(BuildContext context, String title) {
    // ... (code for this is unchanged)
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}