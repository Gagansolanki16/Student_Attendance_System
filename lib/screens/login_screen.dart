import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_project/services/auth_service.dart';
import 'package:flutter_project/utils/app_routes.dart';
import 'package:flutter_project/widgets/custom_button.dart';
import 'package:flutter_project/screens/forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // vvv --- THIS IS THE ONLY PART THAT HAS CHANGED --- vvv
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    final auth = Provider.of<AuthService>(context, listen: false);

    // 1. Call the updated login method
    final Map<String, dynamic> result = await auth.login(
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
    );
    
    if (!mounted) return;

    // 2. Check for an error in the result Map
    final error = result['error'];
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
    } else {
      // 3. No error, so get the role
      final role = result['role'];

      // 4. Navigate based on the role!
      if (role == 'Teacher') {
        // Go to teacher dashboard
        Navigator.of(context).pushReplacementNamed(AppRoutes.teacherHome);
      } else if (role == 'Student') {
        // Go to student dashboard
        Navigator.of(context).pushReplacementNamed(AppRoutes.studentHome);
      } else {
        // Fallback in case role is missing
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Role not found!'), backgroundColor: Colors.red));
      }
    }
  }
  // ^^^ --- END OF THE CHANGED SECTION --- ^^^

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      backgroundColor: const Color.fromARGB(255, 98, 201, 117),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => v!.isEmpty || !v.contains('@') ? 'Enter a valid email' : null,
                ),
                const SizedBox(height: 15),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
                  obscureText: true,
                  validator: (v) => v!.length < 6 ? 'Password cannot be empty' : null,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()),
                      );
                    },
                    child: const Text(
                      'Forgot Password?',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                Consumer<AuthService>(
                  builder: (context, auth, child) => auth.isLoading
                      ? const CircularProgressIndicator()
                      : CustomButton(text: 'Login', onPressed: _submitForm),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}