import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _inputController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  // Steps: 0=input, 1=sms_code, 2=new_password, 3=done
  int _step = 0;
  bool _isPhone = false;
  String? _resolvedEmail;
  String? _verificationId;

  @override
  void dispose() {
    _inputController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<String?> _findEmailByPhone(String phone) async {
    final q = await FirebaseFirestore.instance
        .collection('users')
        .where('phone', isEqualTo: phone)
        .limit(1)
        .get();
    if (q.docs.isNotEmpty) return q.docs.first.data()['email'] as String?;
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _errorMessage = null; });
    final locale = context.read<LocaleProvider>();
    final input = _inputController.text.trim();

    try {
      if (input.contains('@')) {
        // Email reset
        _isPhone = false;
        await FirebaseAuth.instance.sendPasswordResetEmail(email: input);
        setState(() { _step = 3; _resolvedEmail = input; });
      } else {
        // Phone reset via SMS
        _isPhone = true;
        final email = await _findEmailByPhone(input);
        if (email == null) {
          setState(() => _errorMessage = locale.isKurdish
              ? '⚠️ هیچ هەژمارێک بەم ژمارەیە نەدۆزرایەوە'
              : locale.isArabic
                  ? '⚠️ لا يوجد حساب بهذا الرقم'
                  : '⚠️ No account found with this number');
          return;
        }
        _resolvedEmail = email;

        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
        setState(() { _step = 3; _isPhone = false; });
      }
    } catch (e) {
      setState(() => _errorMessage = '⚠️ \$e');
    } catch (e) {
      if (mounted) setState(() { _errorMessage = '⚠️ \$e'; _isLoading = false; });
    }
  }

  Future<void> _verifyCode() async {
    if (_codeController.text.trim().length < 6) return;
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: _codeController.text.trim(),
      );
      // Sign in temporarily to verify
      await FirebaseAuth.instance.signInWithCredential(credential);
      setState(() { _step = 2; });
    } on FirebaseAuthException catch (e) {
      final locale = context.read<LocaleProvider>();
      setState(() => _errorMessage = locale.isKurdish
          ? '⚠️ کۆدی هەڵەیە'
          : locale.isArabic ? '⚠️ الرمز غير صحيح' : '⚠️ Invalid code');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _setNewPassword() async {
    if (_newPasswordController.text.length < 8) return;
    setState(() { _isLoading = true; _errorMessage = null; });
    final locale = context.read<LocaleProvider>();
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.updatePassword(_newPasswordController.text.trim());
        await FirebaseAuth.instance.signOut();
        setState(() => _step = 3);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _errorMessage = '⚠️ \${e.message}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0061AF)),
          onPressed: () => _step == 0 ? context.go('/login') : setState(() { _step = 0; _errorMessage = null; }),
        ),
        title: Text(
          locale.isKurdish ? 'گۆڕینی وشەی نهێنی' : locale.isArabic ? 'إعادة تعيين كلمة المرور' : 'Reset Password',
          style: const TextStyle(color: Color(0xFF0D0D1A), fontSize: 16),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Progress indicator
            Row(
              children: List.generate(3, (i) => Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                  height: 4,
                  decoration: BoxDecoration(
                    color: _step > i ? const Color(0xFF0061AF) : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              )),
            ),
            const SizedBox(height: 28),

            if (_errorMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.red.shade400, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_errorMessage!, style: TextStyle(color: Colors.red.shade700, fontSize: 13))),
                ]),
              ),

            if (_step == 0) _buildStep0(locale),
            if (_step == 1) _buildStep1(locale),
            if (_step == 2) _buildStep2(locale),
            if (_step == 3) _buildStep3(locale),
          ],
        ),
      ),
    );
  }

  Widget _buildStep0(LocaleProvider locale) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(color: const Color(0xFF0061AF).withOpacity(0.1), borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.lock_reset_rounded, color: Color(0xFF0061AF), size: 32),
          ),
          const SizedBox(height: 20),
          Text(
            locale.isKurdish ? 'وشەی نهێنیت لەبیرچووە؟' : locale.isArabic ? 'نسيت كلمة المرور؟' : 'Forgot Password?',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            locale.isKurdish
                ? 'ئیمەیڵ یان ژمارەی مۆبایلەکەت بنووسە'
                : locale.isArabic
                    ? 'أدخل بريدك الإلكتروني أو رقم هاتفك'
                    : 'Enter your email or phone number',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          const SizedBox(height: 28),
          TextFormField(
            controller: _inputController,
            textDirection: TextDirection.ltr,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: locale.isKurdish ? 'ئیمەیڵ یان ژمارەی مۆبایل' : locale.isArabic ? 'البريد أو رقم الهاتف' : 'Email or Phone',
              prefixIcon: const Icon(Icons.contact_mail_outlined, color: Color(0xFF0061AF)),
              hintText: 'example@mail.com  |  07501234567',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
              filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor,
            ),
            validator: (v) => v == null || v.isEmpty
                ? (locale.isKurdish ? 'زانیاری داخڵ بکە' : 'Enter email or phone') : null,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0061AF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _isLoading
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(locale.isKurdish ? 'بەردەوام بە' : locale.isArabic ? 'متابعة' : 'Continue',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1(LocaleProvider locale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(18)),
          child: const Icon(Icons.sms_outlined, color: Colors.green, size: 32),
        ),
        const SizedBox(height: 20),
        Text(locale.isKurdish ? 'کۆدی SMS' : locale.isArabic ? 'رمز التحقق' : 'SMS Code',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(
          locale.isKurdish
              ? 'کۆدی ٦ ژمارەیی کە نێردراوە بۆ ژمارەکەت بنووسە'
              : locale.isArabic
                  ? 'أدخل الرمز المكون من 6 أرقام المرسل إلى هاتفك'
                  : 'Enter the 6-digit code sent to your phone',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
        ),
        const SizedBox(height: 28),
        TextFormField(
          controller: _codeController,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: locale.isKurdish ? 'کۆدی دڵنیاکردنەوە' : locale.isArabic ? 'رمز التحقق' : 'Verification Code',
            prefixIcon: const Icon(Icons.pin_outlined, color: Color(0xFF0061AF)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
            filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity, height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _verifyCode,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0061AF),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: _isLoading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : Text(locale.isKurdish ? 'دڵنیاکردنەوە' : locale.isArabic ? 'تحقق' : 'Verify',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2(LocaleProvider locale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(color: Colors.purple.withOpacity(0.1), borderRadius: BorderRadius.circular(18)),
          child: const Icon(Icons.lock_outline, color: Colors.purple, size: 32),
        ),
        const SizedBox(height: 20),
        Text(locale.isKurdish ? 'وشەی نهێنی نوێ' : locale.isArabic ? 'كلمة مرور جديدة' : 'New Password',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(
          locale.isKurdish ? 'وشەی نهێنی نوێت بنووسە' : locale.isArabic ? 'أدخل كلمة مرورك الجديدة' : 'Enter your new password',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
        ),
        const SizedBox(height: 28),
        TextFormField(
          controller: _newPasswordController,
          obscureText: _obscurePassword,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: locale.isKurdish ? 'وشەی نهێنی نوێ' : locale.isArabic ? 'كلمة المرور الجديدة' : 'New Password',
            prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF0061AF)),
            suffixIcon: IconButton(
              icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.grey),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
            filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor,
            helperText: locale.isKurdish ? 'کەمترین ٨ پیت، پیتی گەورە، ژمارە و هێما' : 'Min 8 chars, uppercase, number & symbol',
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity, height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _setNewPassword,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: _isLoading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : Text(locale.isKurdish ? 'پاشەکەوتکردن' : locale.isArabic ? 'حفظ' : 'Save Password',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildStep3(LocaleProvider locale) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
            child: Icon(Icons.check_circle_outline, color: Colors.green.shade600, size: 48),
          ),
          const SizedBox(height: 24),
          Text(
            locale.isKurdish ? 'سەرکەوتوو بوو! ✅' : locale.isArabic ? 'تم بنجاح! ✅' : 'Success! ✅',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            _isPhone
                ? (locale.isKurdish ? 'وشەی نهێنیەکەت گۆڕدرا. ئێستا دەتوانیت بچیتە ژوورەوە.' : locale.isArabic ? 'تم تغيير كلمة المرور. يمكنك الآن تسجيل الدخول.' : 'Password changed. You can now login.')
                : (locale.isKurdish ? 'لینکی گۆڕین نێردرا بۆ: $_resolvedEmail' : locale.isArabic ? 'تم إرسال الرابط إلى: $_resolvedEmail' : 'Reset link sent to: $_resolvedEmail'),
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton(
              onPressed: () => context.go('/login'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0061AF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                locale.isKurdish ? 'چوونەژوورەوە' : locale.isArabic ? 'تسجيل الدخول' : 'Login',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
