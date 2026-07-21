import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../config/theme.dart';
import 'login_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _loading = false;
  bool _codeSent = false;
  bool _obscure = true;

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;

    setState(() => _loading = true);

    try {
      final data = await ApiService.forgotPassword(email);
      if (!mounted) return;

      if (data['success'] == true) {
        setState(() => _codeSent = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.read<LangService>().t('تم إرسال الكود', 'Code sent')),
            backgroundColor: AppTheme.success),
        );
      } else {
        _showError(data['message'] ?? 'Error');
      }
    } catch (e) {
      _showError('Connection error');
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    final code = _codeController.text.trim();
    final newPassword = _newPasswordController.text;

    if (code.isEmpty || newPassword.isEmpty) return;

    setState(() => _loading = true);

    try {
      final data = await ApiService.resetPassword(email, code, newPassword);
      if (!mounted) return;

      if (data['success'] == true) {
        final lang = context.read<LangService>();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.t('تم تغيير كلمة المرور', 'Password changed')),
            backgroundColor: AppTheme.success),
        );
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      } else {
        _showError(data['message'] ?? 'Error');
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
        appBar: AppBar(title: Text(lang.t('استعادة كلمة المرور', 'Reset Password'))),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.lock_reset, size: 64, color: AppTheme.primary),
                const SizedBox(height: 24),
                TextField(
                  controller: _emailController,
                  enabled: !_codeSent,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: lang.t('البريد الإلكتروني أو الهاتف', 'Email or Phone'),
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                ),
                if (_codeSent) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _codeController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: lang.t('الكود', 'Code'),
                      prefixIcon: const Icon(Icons.pin),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _newPasswordController,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: lang.t('كلمة المرور الجديدة', 'New Password'),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _loading ? null : (_codeSent ? _resetPassword : _sendCode),
                    child: _loading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(_codeSent
                          ? lang.t('تغيير كلمة المرور', 'Reset Password')
                          : lang.t('إرسال الكود', 'Send Code')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }
}
