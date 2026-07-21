import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../config/theme.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  bool _obscureConfirm = true;
  String? _passwordError;

  Future<void> _signup() async {
    final lang = context.read<LangService>();
    final email = _emailController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;
    final phone = _phoneController.text.trim();

    if (email.isEmpty || username.isEmpty || password.isEmpty) {
      _showError(lang.t('يرجى ملء جميع الحقول', 'Please fill all fields'));
      return;
    }

    if (password.length < 6) {
      setState(() => _passwordError = lang.t(
          'كلمة المرور يجب أن تكون 6 أحرف على الأقل',
          'Password must be at least 6 characters'));
      return;
    }

    if (password != confirmPassword) {
      setState(() => _passwordError = lang.t(
          'كلمة المرور غير متطابقة', 'Passwords do not match'));
      return;
    }

    setState(() {
      _passwordError = null;
      _loading = true;
    });

    try {
      final data = await ApiService.signup(email, username, password, phone: phone);

      if (!mounted) return;

      if (data['needsVerification'] == true) {
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => VerifyEmailScreen(email: email),
        ));
      } else if (data['token'] != null) {
        await ApiService.saveToken(data['token']);
      } else {
        _showError(data['message'] ?? 'Signup failed');
      }
    } catch (e) {
      _showError('Connection error');
    }

    if (mounted) setState(() => _loading = false);
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();
    return Directionality(
      textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Language switcher
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _langButton('العربية', lang.isAr, () {
                        if (!lang.isAr) lang.toggle();
                      }),
                      const SizedBox(width: 8),
                      _langButton('English', !lang.isAr, () {
                        if (lang.isAr) lang.toggle();
                      }),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Center(child: Text('👥', style: TextStyle(fontSize: 36))),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    lang.t('إنشاء حساب', 'Create Account'),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lang.t('إدارة عملائك بكفاءة وأمان', 'Manage your clients efficiently and securely'),
                    style: TextStyle(color: AppTheme.textLight, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  // Email
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: lang.t('البريد الإلكتروني', 'Email Address'),
                      hintText: lang.t('أدخل البريد الإلكتروني', 'Enter your email address'),
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Username
                  TextField(
                    controller: _usernameController,
                    decoration: InputDecoration(
                      labelText: lang.t('اسم المستخدم', 'Username'),
                      hintText: lang.t('أدخل اسم المستخدم', 'Enter username'),
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Phone (optional)
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: lang.t('رقم الهاتف (اختياري)', 'Phone Number (optional)'),
                      hintText: lang.t('أدخل رقم الهاتف', 'Enter phone number'),
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Password
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: lang.t('كلمة المرور', 'Password'),
                      hintText: '••••••••',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Confirm Password
                  TextField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirm,
                    decoration: InputDecoration(
                      labelText: lang.t('تأكيد كلمة المرور', 'Confirm Password'),
                      hintText: '••••••••',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      errorText: _passwordError,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Signup button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _signup,
                      child: _loading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(lang.t('إنشاء الحساب', 'Create Account'), style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(lang.t('لديك حساب بالفعل؟', 'Already have an account?'),
                          style: const TextStyle(fontSize: 14)),
                      TextButton(
                        onPressed: () => Navigator.pushReplacement(context,
                          MaterialPageRoute(builder: (_) => const LoginScreen())),
                        child: Text(lang.t('تسجيل الدخول', 'Sign in'),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _langButton(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppTheme.primary : Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.primary),
        ),
        child: Text(label,
          style: TextStyle(
            color: active ? Colors.white : AppTheme.primary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }
}
