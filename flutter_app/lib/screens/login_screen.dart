import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../config/theme.dart';
import '../widgets/theme_picker_button.dart';
import 'signup_screen.dart';
import 'verify_email_screen.dart';
import 'forgot_password_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  bool _rememberMe = false;

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) return;

    setState(() => _loading = true);

    try {
      final data = await ApiService.login(email, password, rememberMe: _rememberMe)
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (data['needsVerification'] == true) {
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => VerifyEmailScreen(email: data['email'] ?? email),
        ));
        return;
      }

      if (data['token'] != null) {
        await ApiService.saveToken(data['token']);
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      } else {
        final lang = context.read<LangService>();
        _showError(data['message'] ?? lang.t('فشل تسجيل الدخول', 'Login failed'));
      }
    } catch (e) {
      final lang = context.read<LangService>();
      if (e.toString().contains('TimeoutException')) {
        _showError(lang.t('انتهت المهلة - تأكد من تشغيل السيرفر', 'Timeout - make sure server is running'));
      } else if (e.toString().contains('SocketException') || e.toString().contains('Connection')) {
        _showError(lang.t('لا يمكن الاتصال بالسيرفر', 'Cannot connect to server'));
      } else {
        _showError(lang.t('خطأ في الاتصال', 'Connection error'));
      }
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
        body: Stack(
          children: [
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Language switcher at top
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
                  // Icon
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
                    lang.t('مرحباً بعودتك', 'Welcome Back'),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lang.t('إدارة عملائك بكفاءة وأمان', 'Manage your clients efficiently and securely'),
                    style: TextStyle(color: AppTheme.textLight, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  // Email field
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
                  // Password field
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
                    onSubmitted: (_) => _login(),
                  ),
                  const SizedBox(height: 12),
                  // Remember me + Forgot password
                  Row(
                    children: [
                      Checkbox(
                        value: _rememberMe,
                        onChanged: (v) => setState(() => _rememberMe = v ?? false),
                        activeColor: AppTheme.primary,
                      ),
                      Text(lang.t('تذكرني', 'Remember me'), style: const TextStyle(fontSize: 14)),
                      const Spacer(),
                      TextButton(
                        onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                        child: Text(lang.t('نسيت كلمة المرور؟', 'Forgot password?')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Login button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _login,
                      child: _loading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(lang.t('تسجيل الدخول', 'Sign In'), style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Sign up link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(lang.t('ليس لديك حساب؟', "Don't have an account?"),
                          style: const TextStyle(fontSize: 14)),
                      TextButton(
                        onPressed: () => Navigator.pushReplacement(context,
                          MaterialPageRoute(builder: (_) => const SignupScreen())),
                        child: Text(lang.t('إنشاء حساب', 'Sign Up'),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const ThemePickerButton(),
          ],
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
    _passwordController.dispose();
    super.dispose();
  }
}
