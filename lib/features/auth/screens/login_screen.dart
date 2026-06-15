import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:ui' show Locale;
import '../../../core/localization/locale_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _errorMessage = null;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Resolve email from username or phone
  Future<String?> _resolveEmail(String input) async {
    // If it looks like an email, use directly
    if (input.contains('@')) return input;

    final trimmed = input.trim();
    final lower = trimmed.toLowerCase();

    // Try exact username match
    final usernameQuery = await FirebaseFirestore.instance
        .collection('users').where('username', isEqualTo: trimmed).limit(1).get();
    if (usernameQuery.docs.isNotEmpty) return usernameQuery.docs.first.data()['email'] as String?;

    // Try lowercase username
    final lowerQuery = await FirebaseFirestore.instance
        .collection('users').where('username', isEqualTo: lower).limit(1).get();
    if (lowerQuery.docs.isNotEmpty) return lowerQuery.docs.first.data()['email'] as String?;

    // Try name match
    final nameQuery = await FirebaseFirestore.instance
        .collection('users').where('name', isEqualTo: trimmed).limit(1).get();
    if (nameQuery.docs.isNotEmpty) return nameQuery.docs.first.data()['email'] as String?;

    // Try phone - only if phone is unique enough (starts with 07 or +964)
    if (trimmed.startsWith('07') || trimmed.startsWith('+964') || trimmed.startsWith('964')) {
      final phoneQuery = await FirebaseFirestore.instance
          .collection('users').where('phone', isEqualTo: trimmed).limit(1).get();
      if (phoneQuery.docs.isNotEmpty) return phoneQuery.docs.first.data()['email'] as String?;
    }

    // Try searching all users for partial username match
    final allUsers = await FirebaseFirestore.instance.collection('users').get();
    for (final doc in allUsers.docs) {
      final data = doc.data();
      final username = (data['username'] ?? '').toString().toLowerCase();
      final name = (data['name'] ?? '').toString().toLowerCase();
      if (username == lower || name == lower) {
        return data['email'] as String?;
      }
      // username without suffix (e.g. "kaiwan" matches "kaiwan_2026")
      if (username.startsWith(lower + '_') || username.startsWith(lower + '.')) {
        return data['email'] as String?;
      }
    }
    return null;
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _errorMessage = null; });
    final locale = context.read<LocaleProvider>();
    try {
      final input = _emailController.text.trim();
      final email = await _resolveEmail(input);
      if (email == null) {
        setState(() => _errorMessage = locale.isKurdish
            ? '⚠️ هیچ هەژمارێک بەم زانیارییە نەدۆزرایەوە'
            : locale.isArabic
                ? '⚠️ لا يوجد حساب بهذه المعلومات'
                : '⚠️ No account found with this info');
        return;
      }
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: _passwordController.text.trim(),
      );
      if (mounted) context.go('/home');
    } on FirebaseAuthException catch (e) {
      setState(() {
        if (locale.isKurdish) {
          _errorMessage = e.code == 'user-not-found'
              ? '⚠️ هیچ هەژمارێک نەدۆزرایەوە'
              : e.code == 'wrong-password' || e.code == 'invalid-credential'
                  ? '⚠️ زانیاری هەڵەیە'
                  : '⚠️ هەڵەی چوونەژوورەوە';
        } else if (locale.isArabic) {
          _errorMessage = e.code == 'user-not-found'
              ? '⚠️ لا يوجد حساب'
              : e.code == 'wrong-password' || e.code == 'invalid-credential'
                  ? '⚠️ معلومات غير صحيحة'
                  : '⚠️ خطأ في تسجيل الدخول';
        } else {
          _errorMessage = e.code == 'user-not-found'
              ? '⚠️ No account found'
              : e.code == 'wrong-password' || e.code == 'invalid-credential'
                  ? '⚠️ Invalid credentials'
                  : '⚠️ Login error';
        }
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.addScope('email');
        final result = await FirebaseAuth.instance.signInWithPopup(provider);
        await _createUserIfNotExists(result.user);
      } else {
        final googleSignIn = GoogleSignIn();
        final googleUser = await googleSignIn.signIn();
        if (googleUser == null) { setState(() => _isLoading = false); return; }
        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final result = await FirebaseAuth.instance.signInWithCredential(credential);
        await _createUserIfNotExists(result.user);
      }
      if (mounted) context.go('/home');
    } catch (e) {
      setState(() => _errorMessage = '⚠️ Google sign-in failed');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _createUserIfNotExists(User? user) async {
    if (user == null) return;
    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': user.displayName ?? '',
        'email': user.email ?? '',
        'username': '',
        'phone': '',
        'city': '',
        'town': '',
        'school': '',
        'role': 'student',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _forgotPassword() async {
    if (_emailController.text.trim().isEmpty) {
      setState(() => _errorMessage = '⚠️ ئیمەیڵەکەت بنووسە');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: _emailController.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ئیمەیڵی گەڕاندنەوەی وشەی نهێنی نێردرا'), backgroundColor: Colors.green));
      }
    } catch (e) {
      setState(() => _errorMessage = '⚠️ هەڵە: $e');
    }
  }

  Widget _langBtn(BuildContext context, LocaleProvider locale, String code, String? flagAsset, bool hasAsset) {
    final isSelected = locale.locale.languageCode == code;
    return GestureDetector(
      onTap: () => locale.setLocale(Locale(code)),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0061AF) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? const Color(0xFF0061AF) : Colors.grey.shade300),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (hasAsset && flagAsset != null)
            ClipRRect(borderRadius: BorderRadius.circular(2),
              child: Image.asset(flagAsset, width: 18, height: 12, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox()))
          else
            Text(code == 'en' ? '🇬🇧' : '🇸🇦', style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 4),
          Text(code == 'ku' ? 'کوردی' : code == 'en' ? 'English' : 'عربی',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.grey.shade600)),
        ]),
      ),
    );
  }

  Widget _statRow() {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      _statItem('100+', 'کۆرس'),
      Container(width: 1, height: 30, color: Colors.white.withOpacity(0.2), margin: const EdgeInsets.symmetric(horizontal: 20)),
      _statItem('5K+', 'قوتابی'),
      Container(width: 1, height: 30, color: Colors.white.withOpacity(0.2), margin: const EdgeInsets.symmetric(horizontal: 20)),
      _statItem('4.9', 'ڕیتینگ'),
    ]);
  }

  Widget _statItem(String value, String label) {
    return Column(children: [
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
      Text(label, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11)),
    ]);
  }

  Widget _formContent(LocaleProvider locale) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(locale.isKurdish ? 'چوونەژوورەوە' : locale.isArabic ? 'تسجيل الدخول' : 'Login',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF0D0D1A))),
          const SizedBox(height: 6),
          Text(locale.isKurdish ? 'بەخێربێیتەوە!' : locale.isArabic ? 'مرحباً بعودتك!' : 'Welcome back!',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
          const SizedBox(height: 28),
          if (_errorMessage != null)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200)),
              child: Row(children: [
                Icon(Icons.warning_amber_rounded, color: Colors.red.shade400, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(_errorMessage!,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 13, fontWeight: FontWeight.w500))),
              ]),
            ),
          TextFormField(
            controller: _emailController,
            textDirection: TextDirection.ltr,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: locale.isKurdish ? 'ئیمەیڵ / ناوی بەکارهێنەر / ژمارە' : locale.isArabic ? 'البريد / اسم المستخدم / الهاتف' : 'Email / Username / Phone',
              prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF0061AF)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
              filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
            ),
            validator: (v) => v!.isEmpty ? (locale.isKurdish ? 'ئیمەیڵ داخڵ بکە' : 'Enter email') : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: locale.isKurdish ? 'وشەی نهێنی' : locale.isArabic ? 'كلمة المرور' : 'Password',
              prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF0061AF)),
              suffixIcon: IconButton(
                icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.grey),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
              filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
            ),
            validator: (v) => v!.isEmpty ? (locale.isKurdish ? 'وشەی نهێنی داخڵ بکە' : 'Enter password') : null,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.go('/forgot-password'),
              child: Text(locale.isKurdish ? 'وشەی نهێنیت لەبیرچووە؟' : locale.isArabic ? 'نسيت كلمة المرور؟' : 'Forgot password?',
                style: const TextStyle(color: Color(0xFF0061AF), fontSize: 13)),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _login,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0061AF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _isLoading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : Text(locale.isKurdish ? 'چوونەژوورەوە' : locale.isArabic ? 'تسجيل الدخول' : 'Login',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: Divider(color: Colors.grey.shade300)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(locale.isKurdish ? 'یان' : locale.isArabic ? 'أو' : 'or',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
            ),
            Expanded(child: Divider(color: Colors.grey.shade300)),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              icon: Image.network('https://www.google.com/favicon.ico', width: 20, height: 20,
                  errorBuilder: (_, __, ___) => const Icon(Icons.g_mobiledata, size: 24)),
              label: Text(locale.isKurdish ? 'گووگڵ' : locale.isArabic ? 'جوجل' : 'Google',
                style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500, fontSize: 15)),
              onPressed: _isLoading ? null : _googleSignIn,
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                side: BorderSide(color: Colors.grey.shade300),
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(locale.isKurdish ? 'هەژمارت نییە؟ ' : locale.isArabic ? 'ليس لديك حساب؟ ' : "Don't have an account? ",
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
            GestureDetector(
              onTap: () => context.go('/register'),
              child: Text(locale.isKurdish ? 'تۆمارکردن' : locale.isArabic ? 'سجل الآن' : 'Register',
                style: const TextStyle(color: Color(0xFF0061AF), fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ]),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _langBtn(context, locale, 'ku', 'assets/images/kurdistan_flag.png', true),
            _langBtn(context, locale, 'en', null, false),
            _langBtn(context, locale, 'ar', null, false),
          ]),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 700;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: isWide ? _wideLayout(locale, size) : _narrowLayout(locale, size),
    );
  }

  Widget _wideLayout(LocaleProvider locale, Size size) {
    return Stack(
      children: [
        Row(
          children: [
            // Left blue panel
            Expanded(
              flex: 4,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF000D6B), Color(0xFF0061AF)],
                  ),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset('assets/images/icon.png',
                      width: 100, height: 100, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 100, height: 100,
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(24)),
                        child: const Icon(Icons.school_rounded, color: Colors.white, size: 50))),
                  ),
                  const SizedBox(height: 24),
                  Text(locale.isKurdish ? 'شیکار ئەکادیمی' : locale.isArabic ? 'أكاديمية شيكار' : 'Sheekar Academy',
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(locale.isKurdish ? 'فێربە · گەشەبکە · بەرزبە' : locale.isArabic ? 'تعلم · تطور · تميز' : 'Learn · Grow · Excel',
                    style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14)),
                  const SizedBox(height: 40),
                  Container(width: 60, height: 1, color: Colors.white.withOpacity(0.3)),
                  const SizedBox(height: 40),
                  _statRow(),
                ]),
              ),
            ),
            // Right white form
            Expanded(
              flex: 6,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(40),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: _formContent(locale),
                  ),
                ),
              ),
            ),
          ],
        ),
        // Back to home button
        Positioned(
          top: MediaQuery.of(context).padding.top + 12,
          left: 12,
          child: GestureDetector(
            onTap: () => context.go('/landing'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.home_rounded, color: Color(0xFF0061AF), size: 16),
                const SizedBox(width: 4),
                Text(locale.isKurdish ? 'سەرەتا' : locale.isArabic ? 'الرئيسية' : 'Home',
                  style: const TextStyle(color: Color(0xFF0061AF), fontSize: 12, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _narrowLayout(LocaleProvider locale, Size size) {
    return Stack(
      children: [
        SingleChildScrollView(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 40,
                  bottom: 30, left: 24, right: 24,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF000D6B), Color(0xFF0061AF)],
                  ),
                ),
                child: Column(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset('assets/images/icon.png',
                      width: 72, height: 72, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 72, height: 72,
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                        child: const Icon(Icons.school_rounded, color: Colors.white, size: 36))),
                  ),
                  const SizedBox(height: 12),
                  Text(locale.isKurdish ? 'شیکار ئەکادیمی' : locale.isArabic ? 'أكاديمية شيكار' : 'Sheekar Academy',
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(locale.isKurdish ? 'فێربە · گەشەبکە · بەرزبە' : locale.isArabic ? 'تعلم · تطور · تميز' : 'Learn · Grow · Excel',
                    style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                ]),
              ),
              Container(
                color: const Color(0xFFF0F4FF),
                padding: const EdgeInsets.all(20),
                child: _formContent(locale),
              ),
            ],
          ),
        ),
        // Back to home button
        Positioned(
          top: MediaQuery.of(context).padding.top + 12,
          left: 12,
          child: GestureDetector(
            onTap: () => context.go('/landing'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.home_rounded, color: Color(0xFF0061AF), size: 16),
                const SizedBox(width: 4),
                Text(locale.isKurdish ? 'سەرەتا' : locale.isArabic ? 'الرئيسية' : 'Home',
                  style: const TextStyle(color: Color(0xFF0061AF), fontSize: 12, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}
