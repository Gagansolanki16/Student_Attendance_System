import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({Key? key}) : super(key: key);

  @override
  _ChangePasswordScreenState createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _isCurrentPasswordObscured = true;
  bool _isNewPasswordObscured = true;
  bool _isConfirmPasswordObscured = true;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    // 1. Validate the form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // 2. Get current user and email
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      _showErrorSnackBar("User not found. Please log in again.");
      setState(() { _isLoading = false; });
      return;
    }

    final email = user.email!;
    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;

    try {
      // 3. Re-authenticate the user (security step)
      AuthCredential credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);

      // 4. If re-authentication is successful, update the password
      await user.updatePassword(newPassword);

      // 5. Show success and pop back to settings
      _showSuccessSnackBar("Password updated successfully!");
      if (mounted) {
        Navigator.pop(context);
      }

    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        _showErrorSnackBar("Incorrect current password.");
      } else if (e.code == 'weak-password') {
        _showErrorSnackBar("The new password is too weak.");
      } else {
        _showErrorSnackBar("An error occurred: ${e.message}");
      }
    } catch (e) {
      _showErrorSnackBar("An unexpected error occurred.");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

   void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Change Password"),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                // Subtitle from your image
                Text(
                  "Update your login password",
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 24),

                // Current Password Field
                TextFormField(
                  controller: _currentPasswordController,
                  obscureText: _isCurrentPasswordObscured,
                  decoration: _buildInputDecoration(
                    labelText: "Current Password",
                    isObscured: _isCurrentPasswordObscured,
                    onToggle: () {
                      setState(() {
                        _isCurrentPasswordObscured = !_isCurrentPasswordObscured;
                      });
                    },
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? "Please enter your current password" : null,
                ),
                const SizedBox(height: 16),

                // New Password Field
                TextFormField(
                  controller: _newPasswordController,
                  obscureText: _isNewPasswordObscured,
                  decoration: _buildInputDecoration(
                    labelText: "New Password",
                    isObscured: _isNewPasswordObscured,
                    onToggle: () {
                      setState(() {
                        _isNewPasswordObscured = !_isNewPasswordObscured;
                      });
                    },
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter a new password";
                    }
                    if (value.length < 6) {
                      return "Password must be at least 6 characters";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Confirm New Password Field
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _isConfirmPasswordObscured,
                  decoration: _buildInputDecoration(
                    labelText: "Confirm New Password",
                    isObscured: _isConfirmPasswordObscured,
                    onToggle: () {
                      setState(() {
                        _isConfirmPasswordObscured = !_isConfirmPasswordObscured;
                      });
                    },
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please confirm your new password";
                    }
                    if (value != _newPasswordController.text) {
                      return "Passwords do not match";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                // Update Button
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _isLoading ? null : _updatePassword,
                  child: _isLoading
                      ? const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        )
                      : const Text("Update Password", style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Helper method to build the InputDecoration for password fields
  InputDecoration _buildInputDecoration({
    required String labelText,
    required bool isObscured,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      labelText: labelText,
      border: const OutlineInputBorder(),
      suffixIcon: IconButton(
        icon: Icon(
          isObscured ? Icons.visibility_off : Icons.visibility,
        ),
        onPressed: onToggle,
      ),
    );
  }
}