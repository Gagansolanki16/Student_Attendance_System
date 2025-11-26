import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_project/services/auth_service.dart';
import 'package:flutter_project/utils/app_routes.dart';
import 'package:flutter_project/widgets/custom_button.dart';
import 'package:flutter_project/widgets/role_selector.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // This will now be "Student" or "Teacher" (uppercase)
  String _selectedRole = 'Student'; 
  
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // vvv --- THIS IS THE PART THAT IS CHANGED --- vvv
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = Provider.of<AuthService>(context, listen: false);

    // REMOVED: final roleToSave = _selectedRole.toLowerCase(); 

    final error = await auth.signUp(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      role: _selectedRole, // Pass the role as-is (e.g., "Student")
    );
    
    if (!mounted) return;
    
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
    } else {
      //
      // THE FIX IS HERE:
      //
      // Check the role as-is. We also use .toLowerCase() 
      // just in case, to match the login logic.
      if (_selectedRole.toLowerCase() == 'teacher') {
        Navigator.of(context).pushReplacementNamed(AppRoutes.teacherHome);
      } else {
        Navigator.of(context).pushReplacementNamed(AppRoutes.studentHome);
      }
    }
  }
  // ^^^ --- END OF THE CHANGED SECTION --- ^^^

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 98, 201, 117),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Image.asset('assets/images/signup_image.png', height: 150),
                  const SizedBox(height: 20),
                  RoleSelector(
                    selectedRole: _selectedRole,
                    // This will pass "Student" or "Teacher"
                    onRoleChanged: (role) => setState(() => _selectedRole = role), 
                  ),
                  const SizedBox(height: 30),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)))),
                    validator: (v) => v!.isEmpty ? 'Please enter your name' : null,
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)))),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => v!.isEmpty || !v.contains('@') ? 'Enter a valid email' : null,
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _passwordController,
                    decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)))),
                    obscureText: true,
                    validator: (v) => v!.length < 6 ? 'Password must be at least 6 characters' : null,
                  ),
                  const SizedBox(height: 30),
                  Consumer<AuthService>(
                    builder: (context, auth, child) => auth.isLoading
                        ? const CircularProgressIndicator()
                        : CustomButton(text: 'Sign Up', onPressed: _submitForm),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.login),
                    child: RichText(
                      text: const TextSpan(
                        text: 'Already have an account? ',
                        style: TextStyle(color: Colors.black54, fontSize: 16),
                        children: [TextSpan(text: 'Login', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold))],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }}