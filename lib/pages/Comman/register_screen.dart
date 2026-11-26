import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';
import '../../services/auth_service.dart';
import '../Builder/contractor_dashboard_page.dart';

class RegisterScreen extends StatefulWidget {
  final VoidCallback? onToggleLogin;

  const RegisterScreen({super.key, this.onToggleLogin});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final String email = _emailController.text.trim();
      final String password = _passwordController.text;
      final String name = _nameController.text.trim();
      final String phone = _phoneController.text.trim();

      // Registers exclusively as contractor/builder
      final userModel = await _authService.registerWithEmail(
        name: name,
        email: email,
        password: password,
        role: 'contractor',
        phone: phone,
      );

      if (userModel == null) {
        throw Exception('User creation failed. Please try again.');
      }

      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await currentUser.updateDisplayName(name);
      }

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ContractorDashboardPage()),
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String errorMsg = 'Registration failed.';
      switch (e.code) {
        case 'email-already-in-use':
          errorMsg = 'An account already exists for this email.';
          break;
        case 'weak-password':
          errorMsg = 'Password is too weak. Enter at least 6 characters.';
          break;
        case 'invalid-email':
          errorMsg = 'The email address is not formatted correctly.';
          break;
        case 'configuration-not-found':
          errorMsg = 'Email/Password sign-in is not enabled in Firebase Console.';
          break;
        case 'network-request-failed':
          errorMsg = 'Network error. Please check your internet connection.';
          break;
        default:
          if (e.message != null) errorMsg = e.message!;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppColors.error,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Registration Error: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Builder Registration')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Create Builder Account', style: AppTextStyles.heading1),
                const SizedBox(height: 8),
                Text(
                  'Register your company or contractor profile',
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: 25),

                // Full Name / Company Name
                TextFormField(
                  controller: _nameController,
                  validator: (val) =>
                  val == null || val.trim().isEmpty ? 'Enter your name / firm' : null,
                  decoration: const InputDecoration(
                    labelText: 'Full Name / Company Name',
                    hintText: 'e.g. Apex Builders',
                    prefixIcon: Icon(Icons.business_outlined),
                  ),
                ),
                const SizedBox(height: 20),

                // Email
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Enter an email';
                    }
                    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
                    if (!emailRegex.hasMatch(val.trim())) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Work Email',
                    hintText: 'builder@example.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 20),

                // Phone Number
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Contact Phone (Optional)',
                    hintText: 'Enter contact phone',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 20),

                // Password
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  validator: (val) =>
                  val == null || val.length < 6 ? 'Minimum 6 characters' : null,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Create a password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Confirm Password
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  validator: (val) => val != _passwordController.text
                      ? 'Passwords do not match'
                      : null,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    hintText: 'Re-enter your password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                              () => _obscureConfirmPassword = !_obscureConfirmPassword),
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleRegister,
                    child: _isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text('Create Builder Account'),
                  ),
                ),

                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () {
                      if (widget.onToggleLogin != null) {
                        widget.onToggleLogin!();
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Already have an account? Sign In'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}