import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../config/theme.dart';
import 'home_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String email;
  const VerifyEmailScreen({super.key, required this.email});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  bool _loading = false;
  int _resendTimer = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _resendTimer = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendTimer > 0) {
        setState(() => _resendTimer--);
      } else {
        t.cancel();
      }
    });
  }

  String get _code => _controllers.map((c) => c.text).join();

  Future<void> _verify() async {
    if (_code.length != 6) return;
    setState(() => _loading = true);

    try {
      final data = await ApiService.verifyEmail(widget.email, _code);
      if (!mounted) return;

      if (data['token'] != null) {
        await ApiService.saveToken(data['token']);
        if (!mounted) return;
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      } else {
        _showError(data['message'] ?? 'Verification failed');
      }
    } catch (e) {
      _showError('Connection error');
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _resend() async {
    if (_resendTimer > 0) return;
    try {
      await ApiService.resendCode(widget.email);
      _startTimer();
      if (!mounted) return;
      final lang = context.read<LangService>();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(lang.t('تم إرسال الكود', 'Code sent')),
            backgroundColor: AppTheme.success),
      );
    } catch (e) {
      _showError('Error');
    }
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
        appBar: AppBar(title: Text(lang.t('تأكيد البريد', 'Verify Email'))),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.mark_email_read_outlined,
                    size: 64, color: AppTheme.primary),
                const SizedBox(height: 24),
                Text(lang.t('أدخل الكود المرسل إلى', 'Enter the code sent to'),
                    style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 8),
                Text(widget.email,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppTheme.primary)),
                const SizedBox(height: 32),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                        6,
                        (i) => Container(
                              width: 48,
                              height: 56,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              child: TextField(
                                controller: _controllers[i],
                                focusNode: _focusNodes[i],
                                textAlign: TextAlign.center,
                                keyboardType: TextInputType.number,
                                maxLength: 1,
                                style: const TextStyle(
                                    fontSize: 22, fontWeight: FontWeight.bold),
                                decoration:
                                    const InputDecoration(counterText: ''),
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly
                                ],
                                onChanged: (v) {
                                  if (v.isNotEmpty && i < 5) {
                                    _focusNodes[i + 1].requestFocus();
                                  }
                                  if (v.isEmpty && i > 0) {
                                    _focusNodes[i - 1].requestFocus();
                                  }
                                  if (_code.length == 6) _verify();
                                },
                              ),
                            )),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _verify,
                    child: _loading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : Text(lang.t('تأكيد', 'Verify')),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _resendTimer > 0 ? null : _resend,
                  child: Text(_resendTimer > 0
                      ? '${lang.t('إعادة الإرسال بعد', 'Resend after')} $_resendTimer${lang.t(' ثانية', 's')}'
                      : lang.t('إعادة إرسال الكود', 'Resend Code')),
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
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _focusNodes) {
      n.dispose();
    }
    super.dispose();
  }
}
