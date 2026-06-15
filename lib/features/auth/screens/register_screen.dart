import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:ui' show Locale;
import '../../../core/localization/locale_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _cityController = TextEditingController();
  final _schoolController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  String? _emailError;
  bool _otpSent = false;
  bool _otpVerified = false;
  String _generatedOtp = '';
  final _otpController = TextEditingController();
  String _verifiedPhone = '';
  String _verificationId = '';
  PhoneAuthCredential? _phoneCredential;
  bool _obscurePassword = true;
  String? _errorMessage;
  String _password = '';
  String _username = '';
  String? _selectedCity;
  String? _selectedTown;

  static const Map<String, Map<String, String>> _cityNames = {
    'Erbil':         {'ku': 'هەولێر',     'ar': 'أربيل',       'en': 'Erbil'},
    'Sulaymaniyah':  {'ku': 'سلێمانی',    'ar': 'السليمانية',  'en': 'Sulaymaniyah'},
    'Duhok':         {'ku': 'دهۆک',       'ar': 'دهوك',        'en': 'Duhok'},
    'Halabja':       {'ku': 'ھەڵەبجە',   'ar': 'حلبجة',       'en': 'Halabja'},
    'Other':         {'ku': 'شارێکی تر',  'ar': 'مدينة أخرى',  'en': 'Other'},
  };

  static const Map<String, Map<String, Map<String, String>>> _townNames = {
    'Erbil': {
      'Soran':     {'ku': 'سۆران',    'ar': 'سوران',     'en': 'Soran'},
      'Shaqlawa':  {'ku': 'شەقڵاوە', 'ar': 'شقلاوة',    'en': 'Shaqlawa'},
      'Koya':      {'ku': 'کۆیە',    'ar': 'كوية',      'en': 'Koya'},
      'Mergasur':  {'ku': 'مێرگەسوور','ar': 'ميرجاسور', 'en': 'Mergasur'},
      'Rawanduz':  {'ku': 'ڕەوەندز', 'ar': 'روندوز',    'en': 'Rawanduz'},
      'Choman':    {'ku': 'چۆمان',   'ar': 'جومان',     'en': 'Choman'},
      'Khabat':    {'ku': 'خەبات',   'ar': 'خبات',      'en': 'Khabat'},
      'Other':     {'ku': 'قەزایەکی تر','ar': 'قضاء آخر','en': 'Other'},
    },
    'Sulaymaniyah': {
      'Ranya':        {'ku': 'ڕانیە',      'ar': 'رانية',        'en': 'Ranya'},
      'Halabja':      {'ku': 'ھەڵەبجە',  'ar': 'حلبجة',        'en': 'Halabja'},
      'Kalar':        {'ku': 'کەلار',     'ar': 'كلار',         'en': 'Kalar'},
      'Chamchamal':   {'ku': 'چەمچەماڵ', 'ar': 'جمجمال',       'en': 'Chamchamal'},
      'Said Sadiq':   {'ku': 'سەیدسادق', 'ar': 'سيدصادق',      'en': 'Said Sadiq'},
      'Penjwen':      {'ku': 'پەنجوێن',  'ar': 'بنجوين',       'en': 'Penjwen'},
      'Darbandikhan': {'ku': 'دەربەندیخان','ar': 'دربنديخان',  'en': 'Darbandikhan'},
      'Dukan':        {'ku': 'دوکان',     'ar': 'دوكان',        'en': 'Dukan'},
      'Other':        {'ku': 'قەزایەکی تر','ar': 'قضاء آخر',   'en': 'Other'},
    },
    'Duhok': {
      'Zakho':      {'ku': 'زاخۆ',    'ar': 'زاخو',     'en': 'Zakho'},
      'Amedi':      {'ku': 'عەمەدی', 'ar': 'العمادية',  'en': 'Amedi'},
      'Akre':       {'ku': 'عەقرە',  'ar': 'عقرة',      'en': 'Akre'},
      'Bardarash':  {'ku': 'بەردەرەش','ar': 'بردرش',    'en': 'Bardarash'},
      'Shekhan':    {'ku': 'شێخان',  'ar': 'شيخان',     'en': 'Shekhan'},
      'Semel':      {'ku': 'سیمێل',  'ar': 'سيميل',     'en': 'Semel'},
      'Batifa':     {'ku': 'بەتیفە', 'ar': 'بعطوفة',    'en': 'Batifa'},
      'Deralok':    {'ku': 'دێرەلوک','ar': 'ديرلوك',    'en': 'Deralok'},
      'Other':      {'ku': 'قەزایەکی تر','ar': 'قضاء آخر','en': 'Other'},
    },
    'Halabja': {
      'Khurmal':   {'ku': 'خورماڵ',  'ar': 'خورمال',   'en': 'Khurmal'},
      'Byara':     {'ku': 'بیارە',   'ar': 'بيارة',     'en': 'Byara'},
      'Tawela':    {'ku': 'تاوێلە', 'ar': 'تاويلة',    'en': 'Tawela'},
      'Sirwan':    {'ku': 'سیروان',  'ar': 'سيروان',    'en': 'Sirwan'},
      'Bamo':      {'ku': 'بامۆ',   'ar': 'بامو',       'en': 'Bamo'},
      'Zalm':      {'ku': 'زاڵم',   'ar': 'زالم',       'en': 'Zalm'},
      'Ahmad Awa': {'ku': 'ئەحمەد ئاوا','ar': 'أحمد آوا','en': 'Ahmad Awa'},
      'Other':     {'ku': 'قەزایەکی تر','ar': 'قضاء آخر','en': 'Other'},
    },
  };

  String _cityLabel(String key, LocaleProvider locale) {
    final m = _cityNames[key];
    if (m == null) return key;
    if (locale.isKurdish) return m['ku']!;
    if (locale.isArabic) return m['ar']!;
    return m['en']!;
  }

  String _townLabel(String city, String town, LocaleProvider locale) {
    final m = _townNames[city]?[town];
    if (m == null) return town;
    if (locale.isKurdish) return m['ku']!;
    if (locale.isArabic) return m['ar']!;
    return m['en']!;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _cityController.dispose();
    _schoolController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _showVerificationDialog(String email) {
    final locale = context.read<LocaleProvider>();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 70, height: 70,
            decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
            child: const Icon(Icons.mark_email_read_rounded, color: Colors.green, size: 40)),
          const SizedBox(height: 16),
          Text(
            locale.isKurdish ? '✅ تۆمارکردن سەرکەوتوو بوو!' : locale.isArabic ? '✅ تم التسجيل بنجاح!' : '✅ Registration Successful!',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            locale.isKurdish
              ? 'ئیمەیڵی دڵنیاکردنەوە نێردرا بۆ:\n$email\n\nتکایە ئیمەیڵەکەت بپشکنە و لینکی دڵنیاکردنەوە کلیک بکە.'
              : locale.isArabic
              ? 'تم إرسال بريد التحقق إلى:\n$email\n\nيرجى التحقق من بريدك والنقر على رابط التفعيل.'
              : 'Verification email sent to:\n$email\n\nPlease check your email and click the verification link.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                context.go('/login');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0061AF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: Text(
                locale.isKurdish ? 'چوونە ژوورەوە' : locale.isArabic ? 'تسجيل الدخول' : 'Go to Login',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              try {
                final user = FirebaseAuth.instance.currentUser;
                await user?.sendEmailVerification();
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(locale.isKurdish ? '✅ دووبارە نێردرا' : '✅ Resent'), backgroundColor: Colors.green));
              } catch (e) {}
            },
            child: Text(
              locale.isKurdish ? 'دووبارە ناردن' : locale.isArabic ? 'إعادة الإرسال' : 'Resend Email',
              style: const TextStyle(color: Color(0xFF0061AF)))),
        ]),
      ),
    );
  }

  String _generateOtp() {
    final random = DateTime.now().millisecondsSinceEpoch % 900000 + 100000;
    return random.toString();
  }

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) return;
    final clean = phone.replaceAll(RegExp(r'[\s\-\+\(\)]'), '');
    if (clean.length < 7) return;

    // Check if phone already used
    final phoneUsed = await _isPhoneAlreadyUsed(phone);
    if (phoneUsed && mounted) {
      final locale = context.read<LocaleProvider>();
      setState(() => _errorMessage = locale.isKurdish
          ? '⚠️ ئەم ژمارەیە پێشتر تۆمارکراوە'
          : locale.isArabic ? '⚠️ هذا الرقم مسجل بالفعل' : '⚠️ Phone already registered');
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Format phone number with country code
      String formatted = phone;
      if (!formatted.startsWith('+')) formatted = '+964' + clean.replaceFirst(RegExp(r'^0'), '');

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: formatted,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verify on Android
          setState(() { _otpVerified = true; _verifiedPhone = phone; _isLoading = false; });
        },
        verificationFailed: (FirebaseAuthException e) {
          setState(() {
            _isLoading = false;
            _errorMessage = '⚠️ ' + (e.message ?? 'Verification failed');
          });
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _otpSent = true;
            _isLoading = false;
            _errorMessage = null;
          });
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
      return; // return early, rest handled by callbacks above

      // Show OTP to user (in production, send via SMS)
      if (mounted) {
        setState(() { _otpSent = true; _isLoading = false; });
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('کۆدی دڵنیاکردنەوە', textAlign: TextAlign.center),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.sms_rounded, size: 48, color: Color(0xFF0061AF)),
              const SizedBox(height: 12),
              Text('کۆدی دڵنیاکردنەوەکەت:', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(color: const Color(0xFF0061AF).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Text(_generatedOtp,
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF0061AF), letterSpacing: 8)),
              ),
              const SizedBox(height: 8),
              Text('٥ خولەک کارا دەبێت', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
            ]),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0061AF), minimumSize: const Size(double.infinity, 44)),
                onPressed: () => Navigator.pop(context),
                child: const Text('باشە', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      setState(() { _isLoading = false; _errorMessage = '⚠️ هەڵە: \$e'; });
    }
  }

  Future<void> _verifyOtp() async {
    final enteredOtp = _otpController.text.trim();
    if (enteredOtp.length != 6) return;
    if (_verificationId.isEmpty) {
      setState(() => _errorMessage = '⚠️ تکایە ئەمڕۆ کۆد بنێرە');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: enteredOtp,
      );
      // Store credential for use during registration
      _phoneCredential = credential;
      setState(() {
        _otpVerified = true;
        _verifiedPhone = _phoneController.text.trim();
        _isLoading = false;
        _errorMessage = null;
      });
    } on FirebaseAuthException catch (e) {
      String msg = '⚠️ کۆدی هەڵە';
      if (e.code == 'invalid-verification-code') msg = '⚠️ کۆدی هەڵەیە، دووبارە هەوڵبدەرەوە';
      if (e.code == 'session-expired') msg = '⚠️ کاتی کۆد تەواوبوو، دووبارە بنێرە';
      setState(() { _isLoading = false; _errorMessage = msg; });
    } catch (e) {
      setState(() { _isLoading = false; _errorMessage = '⚠️ هەڵە: \$e'; });
    }
  }

  Future<bool> _isPhoneAlreadyUsed(String phone) async {
    try {
      final clean = phone.trim();
      if (clean.isEmpty || clean.length < 7) return false;
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('phone', isEqualTo: clean)
          .limit(1)
          .get();
      return snap.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Phone check error: \$e');
      return false; // If check fails, allow registration
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _errorMessage = null; });

    // Check phone not already used
    final phoneUsed = await _isPhoneAlreadyUsed(_phoneController.text.trim());
    if (phoneUsed) {
      if (!mounted) return;
      final locale = context.read<LocaleProvider>();
      setState(() {
        _isLoading = false;
        _errorMessage = locale.isKurdish
          ? '⚠️ ئەم ژمارە مۆبایلە پێشتر تۆمارکراوە، ژمارەیەکی تر بەکاربێنە'
          : locale.isArabic
          ? '⚠️ رقم الهاتف مسجل مسبقاً، يرجى استخدام رقم آخر'
          : '⚠️ This phone number is already registered, use a different one';
      });
      return;
    }
    try {
      // Check username uniqueness
      final usernameCheck = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: _usernameController.text.trim())
          .limit(1)
          .get();
      if (usernameCheck.docs.isNotEmpty) {
        final locale = context.read<LocaleProvider>();
        setState(() => _errorMessage = locale.isKurdish
            ? '⚠️ ئەم ناوی بەکارهێنەرە پێشتر بەکارهاتووە'
            : locale.isArabic
                ? '⚠️ اسم المستخدم مستخدم مسبقاً'
                : '⚠️ This username is already taken');
        return;
      }
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      // Send email verification
      await cred.user!.sendEmailVerification();

      await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
        'username': _usernameController.text.trim(),
        'name': _fullNameController.text.trim(),
        'email': _emailController.text.trim(),
        'city': _selectedCity ?? _cityController.text.trim(),
        'town': _selectedTown ?? '',
        'school': _schoolController.text.trim(),
        'phone': _phoneController.text.trim(),
        'role': 'student',
        'emailVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await cred.user!.updateDisplayName(_fullNameController.text.trim());
      if (mounted) _showVerificationDialog(cred.user!.email ?? '');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final locale = context.read<LocaleProvider>();
      String msg;
      switch (e.code) {
        case 'email-already-in-use':
          msg = locale.isKurdish
            ? '⚠️ ئەم ئیمەیڵە پێشتر تۆمارکراوە، ئیمەیڵێکی تر بەکاربێنە'
            : locale.isArabic
            ? '⚠️ هذا البريد مسجل مسبقاً، استخدم بريداً آخر'
            : '⚠️ This email is already registered, use another';
          break;
        case 'invalid-email':
          msg = locale.isKurdish
            ? '❌ ئیمەیڵ دروست نییە، تکایە دووبارە بنووسە'
            : locale.isArabic
            ? '❌ البريد الإلكتروني غير صالح'
            : '❌ Invalid email address';
          break;
        case 'weak-password':
          msg = locale.isKurdish
            ? '❌ وشەی نهێنی لانیکەم ٦ پیت دەبێت'
            : locale.isArabic
            ? '❌ كلمة المرور قصيرة جداً'
            : '❌ Password too weak, min 6 characters';
          break;
        case 'network-request-failed':
          msg = locale.isKurdish
            ? '❌ کێشەی ئینتەرنێت، پەیوەندیەکەت بپشکنە'
            : locale.isArabic
            ? '❌ خطأ في الشبكة، تحقق من اتصالك'
            : '❌ Network error, check your connection';
          break;
        default:
          msg = locale.isKurdish
            ? '❌ هەڵەی تۆمارکردن: ${e.message ?? e.code}'
            : locale.isArabic
            ? '❌ خطأ في التسجيل: ${e.message ?? e.code}'
            : '❌ Registration error: ${e.message ?? e.code}';
      }
      setState(() => _errorMessage = msg);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        final result = await FirebaseAuth.instance.signInWithPopup(provider);
        final user = result.user!;
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (!doc.exists) {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'name': user.displayName ?? '',
            'email': user.email ?? '',
            'role': 'student',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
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
        final user = result.user!;
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (!doc.exists) {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'name': user.displayName ?? '',
            'email': user.email ?? '',
            'role': 'student',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      if (mounted) context.go('/home');
    } catch (e) {
      setState(() => _errorMessage = '⚠️ Google sign-in failed');
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(locale.isKurdish ? 'تۆمارکردن' : locale.isArabic ? 'إنشاء حساب' : 'Register',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF0D0D1A))),
          const SizedBox(height: 6),
          Text(locale.isKurdish ? 'بەخێربێیت!' : locale.isArabic ? 'أهلاً بك!' : 'Welcome!',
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
          // Username
          TextFormField(
            controller: _usernameController,
            onChanged: (v) => setState(() => _username = v),
            decoration: InputDecoration(
              hintText: 'kurd_user, erbil123...',
              labelText: locale.isKurdish ? 'ناوی بەکارهێنەر' : locale.isArabic ? 'اسم المستخدم' : 'Username',
              prefixIcon: const Icon(Icons.alternate_email, color: Color(0xFF0061AF)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
              filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
            ),
            inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_.]')),
              ],
            validator: (v) {
                if (v == null || v.isEmpty) return locale.isKurdish ? 'ناوی بەکارهێنەر داخڵ بکە' : locale.isArabic ? 'أدخل اسم المستخدم' : 'Enter username';
                if (v.length < 3) return locale.isKurdish ? 'کەمترین ٣ پیت' : locale.isArabic ? 'الحد الأدنى 3 أحرف' : 'Min 3 characters';
                if (v.length > 20) return locale.isKurdish ? 'زۆرترین ٢٠ پیت' : locale.isArabic ? 'الحد الأقصى 20 حرفاً' : 'Max 20 characters';
                if (!RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(v)) return locale.isKurdish ? 'تەنها پیت، ژمارە، _ یان . بەکاربێنە' : locale.isArabic ? 'أحرف وأرقام و _ و . فقط' : 'Letters, numbers, _ or . only';
                if (!v.contains(RegExp(r'[a-zA-Z]'))) return locale.isKurdish ? 'پێویستە کەمترین یەک پیت هەبێت' : locale.isArabic ? 'يجب أن يحتوي على حرف واحد على الأقل' : 'Must contain at least one letter';
                if (!v.contains(RegExp(r'[0-9]'))) return locale.isKurdish ? 'پێویستە کەمترین یەک ژمارە هەبێت' : locale.isArabic ? 'يجب أن يحتوي على رقم واحد على الأقل' : 'Must contain at least one number';
                if (!v.contains(RegExp(r'[_.]'))) return locale.isKurdish ? 'پێویستە _ یان . هەبێت (نموونە: kurd_01)' : locale.isArabic ? 'يجب أن يحتوي على _ أو . (مثال: kurd_01)' : 'Must contain _ or . (e.g. kurd_01)';
                return null;
              },
          ),
          if (_username.isNotEmpty) _UsernameRules(username: _username, locale: locale),
          const SizedBox(height: 16),
          // Full Name
          TextFormField(
            controller: _fullNameController,
            decoration: InputDecoration(
              labelText: locale.isKurdish ? 'ناوی تەواو' : locale.isArabic ? 'الاسم الكامل' : 'Full Name',
              prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF0061AF)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
              filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
            ),
            validator: (v) => v!.isEmpty ? (locale.isKurdish ? 'ناوی تەواو داخڵ بکە' : locale.isArabic ? 'أدخل الاسم الكامل' : 'Enter full name') : null,
          ),
          const SizedBox(height: 16),
          // Email
          TextFormField(
            controller: _emailController,
            textDirection: TextDirection.ltr,
            keyboardType: TextInputType.emailAddress,
            onChanged: (v) async {
              _formKey.currentState?.validate();
              if (v.contains('@') && v.contains('.')) {
                try {
                  await FirebaseAuth.instance.signInWithEmailAndPassword(
                    email: v.trim(), password: 'dummy_check_only');
                  if (mounted) setState(() => _emailError = locale.isKurdish
                      ? '⚠️ ئەم ئیمەیڵە پێشتر تۆمارکراوە'
                      : locale.isArabic ? '⚠️ هذا البريد مسجل بالفعل' : '⚠️ Email already registered');
                } on FirebaseAuthException catch (e) {
                  if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
                    if (mounted) setState(() => _emailError = null);
                  } else if (e.code == 'wrong-password' || e.code == 'user-disabled') {
                    if (mounted) setState(() => _emailError = locale.isKurdish
                        ? '⚠️ ئەم ئیمەیڵە پێشتر تۆمارکراوە'
                        : locale.isArabic ? '⚠️ هذا البريد مسجل بالفعل' : '⚠️ Email already registered');
                  }
                } catch (_) {}
              }
            },
            decoration: InputDecoration(
              labelText: locale.isKurdish ? 'ئیمەیڵ' : locale.isArabic ? 'البريد الإلكتروني' : 'Email',
              prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF0061AF)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
              filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return locale.isKurdish ? 'ئیمەیڵ داخڵ بکە' : locale.isArabic ? 'أدخل البريد الإلكتروني' : 'Enter email';
              final email = v.trim();
              if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(email)) {
                return locale.isKurdish ? '❌ ئیمەیڵ دروست نییە (نموونە: name@gmail.com)' : locale.isArabic ? '❌ البريد غير صالح (مثال: name@gmail.com)' : '❌ Invalid email (e.g. name@gmail.com)';
              }
              if (_emailError != null) return _emailError;
              return null;
            },
          ),
          const SizedBox(height: 16),
          // Password
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textDirection: TextDirection.ltr,
            onChanged: (v) => setState(() => _password = v),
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
            validator: (v) {
              if (v == null || v.length < 8) return locale.isKurdish ? 'کەمترین ٨ پیت' : locale.isArabic ? 'الحد الأدنى 8 أحرف' : 'Minimum 8 characters';
              if (!v.contains(RegExp(r'[A-Z]'))) return locale.isKurdish ? 'پیتی گەورە پێویستە' : locale.isArabic ? 'يجب أن تحتوي على حرف كبير' : 'Must contain uppercase letter';
              if (!v.contains(RegExp(r'[0-9]'))) return locale.isKurdish ? 'ژمارە پێویستە' : locale.isArabic ? 'يجب أن تحتوي على رقم' : 'Must contain a number';
              if (!v.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))) return locale.isKurdish ? 'هێمای تایبەت پێویستە' : locale.isArabic ? 'يجب أن تحتوي على رمز' : 'Must contain a symbol';
              return null;
            },
          ),
          if (_password.isNotEmpty) ...[
            const SizedBox(height: 10),
            _PasswordStrengthIndicator(password: _password, locale: locale),
          ],
          const SizedBox(height: 16),
          // Phone (required)
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9\+\-\s]'))],
            onChanged: (v) async {
              final clean = v.replaceAll(RegExp(r'[\s\-\+\(\)]'), '');
              // Reset OTP state if phone changes
              if (_otpSent || _otpVerified) {
                setState(() { _otpSent = false; _otpVerified = false; _verificationId = ''; _otpController.clear(); });
              }
              // Auto-send OTP when phone is long enough
              if (clean.length >= 10 && !_otpSent && !_isLoading) {
                await _sendOtp();
              }
            },
            validator: (v) {
              if (v == null || v.isEmpty) return locale.isKurdish ? 'ژمارەی مۆبایل داخڵ بکە' : locale.isArabic ? 'أدخل رقم الهاتف' : 'Enter phone number';
              final clean = v.replaceAll(' ', '').replaceAll('-', '').replaceAll('+', '').replaceAll('(', '').replaceAll(')', '');
              if (clean.isEmpty) return locale.isKurdish ? '❌ ژمارە داخڵ بکە' : '❌ Enter number';
              for (int i = 0; i < clean.length; i++) {
                if (clean[i].compareTo('0') < 0 || clean[i].compareTo('9') > 0) {
                  return locale.isKurdish ? '❌ تەنها ژمارە داخڵ بکە' : locale.isArabic ? '❌ أرقام فقط' : '❌ Numbers only';
                }
              }
              if (clean.length < 7) return locale.isKurdish ? '❌ ژمارە کورتە، لانیکەم ٧ ژمارە' : locale.isArabic ? '❌ الرقم قصير، 7 أرقام على الأقل' : '❌ Too short, min 7 digits';
              if (clean.length > 15) return locale.isKurdish ? '❌ ژمارە درێژە' : locale.isArabic ? '❌ الرقم طويل جداً' : '❌ Too long';
              if (!_otpVerified) return locale.isKurdish ? '❌ ژمارە دڵنیابکەرەوە' : locale.isArabic ? '❌ تحقق من رقم الهاتف' : '❌ Please verify phone number';
              return null;
            },
            decoration: InputDecoration(
              labelText: locale.isKurdish ? 'ژمارەی مۆبایل' : locale.isArabic ? 'رقم الهاتف' : 'Phone Number',
              prefixIcon: const Icon(Icons.phone_outlined, color: Color(0xFF0061AF)),
              suffixIcon: _otpVerified
                  ? const Icon(Icons.verified, color: Colors.green)
                  : _isLoading
                      ? const SizedBox(width: 20, height: 20, child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)))
                      : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
              filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
            ),
          ),
          const SizedBox(height: 16),
          // City dropdown (optional)
          DropdownButtonFormField<String>(
            value: _selectedCity,
            decoration: InputDecoration(
              labelText: locale.isKurdish ? 'شار (ئارەزوومەندانە)' : locale.isArabic ? 'المدينة (اختياري)' : 'City (optional)',
              prefixIcon: const Icon(Icons.location_city_outlined, color: Color(0xFF0061AF)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
              filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
            ),
            items: [
              DropdownMenuItem(value: null, child: Text(locale.isKurdish ? 'شار هەڵبژێرە' : locale.isArabic ? 'اختر المدينة' : 'Select city')),
              ...['Erbil', 'Sulaymaniyah', 'Duhok', 'Halabja'].map((c) => DropdownMenuItem(value: c, child: Text(_cityLabel(c, locale)))),
              DropdownMenuItem(value: 'Other', child: Text(locale.isKurdish ? 'شارێکی تر' : locale.isArabic ? 'مدينة أخرى' : 'Other')),
            ],
            onChanged: (v) => setState(() { _selectedCity = v; _selectedTown = null; }),
          ),
          if (_selectedCity == 'Other') ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _cityController,
              decoration: InputDecoration(
                labelText: locale.isKurdish ? 'ناوی شار' : locale.isArabic ? 'اسم المدينة' : 'City name',
                prefixIcon: const Icon(Icons.location_city_outlined, color: Color(0xFF0061AF)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
                filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
              ),
            ),
          ],
          if (_selectedCity != null && _selectedCity != 'Other') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedTown,
              decoration: InputDecoration(
                labelText: locale.isKurdish ? 'قەزا (ئارەزوومەندانە)' : locale.isArabic ? 'القضاء (اختياري)' : 'District (optional)',
                prefixIcon: const Icon(Icons.map_outlined, color: Color(0xFF0061AF)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
                filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
              ),
              items: [
                DropdownMenuItem(value: null, child: Text(locale.isKurdish ? 'قەزا هەڵبژێرە' : locale.isArabic ? 'اختر القضاء' : 'Select district')),
                ...(_townNames[_selectedCity]?.keys ?? []).map((t) => DropdownMenuItem(value: t, child: Text(_townLabel(_selectedCity!, t, locale)))),
              ],
              onChanged: (v) => setState(() => _selectedTown = v),
            ),
          ],
          // OTP Section
          if (!_otpVerified) ...[
            const SizedBox(height: 8),
            if (!_otpSent)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.sms_rounded, size: 18),
                  label: Text(locale.isKurdish ? 'ناردنی کۆدی دڵنیاکردنەوە' : locale.isArabic ? 'إرسال رمز التحقق' : 'Send Verification Code',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: _isLoading ? null : _sendOtp,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFF0061AF)),
                    foregroundColor: const Color(0xFF0061AF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              )
            else ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 8),
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: locale.isKurdish ? 'کۆدی ٦ ژمارەیی' : locale.isArabic ? 'رمز 6 أرقام' : '6-digit code',
                      counterText: '',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: ElevatedButton(
                  onPressed: _isLoading ? null : _verifyOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0061AF),
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(locale.isKurdish ? 'دڵنیابکەرەوە' : locale.isArabic ? 'تحقق' : 'Verify',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                )),
              ]),
              TextButton(
                onPressed: () => setState(() { _otpSent = false; _otpController.clear(); }),
                child: Text(locale.isKurdish ? 'دووبارە بنێرەوە' : locale.isArabic ? 'إعادة الإرسال' : 'Resend code',
                  style: const TextStyle(color: Color(0xFF0061AF))),
              ),
            ],
          ] else ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.shade300)),
              child: Row(children: [
                Icon(Icons.check_circle_rounded, color: Colors.green.shade600, size: 20),
                const SizedBox(width: 8),
                Text(locale.isKurdish ? '✅ ژمارەی مۆبایل دڵنیاکرایەوە' : locale.isArabic ? '✅ تم التحقق من الهاتف' : '✅ Phone verified',
                  style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.w600)),
              ]),
            ),
          ],
          const SizedBox(height: 16),
          // School (optional)
          TextFormField(
            controller: _schoolController,
            decoration: InputDecoration(
              labelText: locale.isKurdish ? 'قوتابخانە (ئارەزوومەندانە)' : locale.isArabic ? 'المدرسة (اختياري)' : 'School (optional)',
              prefixIcon: const Icon(Icons.school_outlined, color: Color(0xFF0061AF)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade400)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
              filled: true, fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? Theme.of(context).cardColor,
            ),
          ),
          const SizedBox(height: 20),
          // Register button
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _register,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0061AF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _isLoading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : Text(locale.isKurdish ? 'تۆمارکردن' : locale.isArabic ? 'إنشاء حساب' : 'Register',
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
            Text(locale.isKurdish ? 'هەژمارت هەیە؟ ' : locale.isArabic ? 'لديك حساب؟ ' : 'Already have an account? ',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
            GestureDetector(
              onTap: () => context.go('/login'),
              child: Text(locale.isKurdish ? 'چوونەژوورەوە' : locale.isArabic ? 'تسجيل الدخول' : 'Login',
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
    );
  }

  Widget _homeButton(LocaleProvider locale) {
    return Positioned(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 700;
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: isWide ? _wideLayout(locale) : _narrowLayout(locale),
      ),
    );
  }

  Widget _wideLayout(LocaleProvider locale) {
    return Stack(
      children: [
        Row(
          children: [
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
        _homeButton(locale),
      ],
    );
  }

  Widget _narrowLayout(LocaleProvider locale) {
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
        _homeButton(locale),
      ],
    );
  }
}

class _PasswordStrengthIndicator extends StatelessWidget {
  final String password;
  final dynamic locale;

  const _PasswordStrengthIndicator({required this.password, required this.locale});

  @override
  Widget build(BuildContext context) {
    final hasMin = password.length >= 8;
    final hasUpper = password.contains(RegExp(r'[A-Z]'));
    final hasNumber = password.contains(RegExp(r'[0-9]'));
    final hasSymbol = password.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'));

    final score = [hasMin, hasUpper, hasNumber, hasSymbol].where((e) => e).length;

    Color barColor = score <= 1 ? Colors.red : score == 2 ? Colors.orange : score == 3 ? Colors.yellow.shade700 : Colors.green;
    String strengthLabel = score <= 1
        ? (locale.isKurdish ? 'لاوازە' : locale.isArabic ? 'ضعيف' : 'Weak')
        : score == 2
            ? (locale.isKurdish ? 'مامناوەندە' : locale.isArabic ? 'متوسط' : 'Fair')
            : score == 3
                ? (locale.isKurdish ? 'باشە' : locale.isArabic ? 'جيد' : 'Good')
                : (locale.isKurdish ? 'بەهێزە' : locale.isArabic ? 'قوي' : 'Strong');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                locale.isKurdish ? 'بەهێزی وشەی نهێنی' : locale.isArabic ? 'قوة كلمة المرور' : 'Password Strength',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              Text(strengthLabel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: barColor)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(4, (i) => Expanded(
              child: Container(
                margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                height: 4,
                decoration: BoxDecoration(
                  color: i < score ? barColor : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            )),
          ),
          const SizedBox(height: 10),
          _Check(label: locale.isKurdish ? 'کەمترین ٨ پیت' : locale.isArabic ? 'الحد الأدنى 8 أحرف' : 'At least 8 characters', ok: hasMin),
          _Check(label: locale.isKurdish ? 'پیتی گەورە (A-Z)' : locale.isArabic ? 'حرف كبير (A-Z)' : 'Uppercase letter (A-Z)', ok: hasUpper),
          _Check(label: locale.isKurdish ? 'ژمارە (0-9)' : locale.isArabic ? 'رقم (0-9)' : 'Number (0-9)', ok: hasNumber),
          _Check(label: locale.isKurdish ? 'هێمای تایبەت (!@#...)' : locale.isArabic ? 'رمز خاص (!@#...)' : 'Symbol (!@#...)', ok: hasSymbol),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  final String label;
  final bool ok;
  const _Check({required this.label, required this.ok});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 16, color: ok ? Colors.green : Colors.grey.shade400),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, color: ok ? Colors.green.shade700 : Colors.grey.shade500)),
        ],
      ),
    );
  }
}

class _UsernameRules extends StatelessWidget {
  final String username;
  final dynamic locale;

  const _UsernameRules({required this.username, required this.locale});

  @override
  Widget build(BuildContext context) {
    final hasMin = username.length >= 3;
    final hasMax = username.length <= 20;
    final hasValidChars = RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(username);
    final hasLetter = username.contains(RegExp(r'[a-zA-Z]'));
    final hasNumber = username.contains(RegExp(r'[0-9]'));
    final hasSymbol = username.contains(RegExp(r'[_.]'));
    final noSpaces = !username.contains(' ');
    final allOk = hasMin && hasMax && hasValidChars && hasLetter && hasNumber && hasSymbol && noSpaces;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: allOk ? Colors.green.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: allOk ? Colors.green.shade300 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                allOk ? Icons.check_circle : Icons.info_outline,
                size: 14,
                color: allOk ? Colors.green : Colors.grey.shade500,
              ),
              const SizedBox(width: 6),
              Text(
                locale.isKurdish
                    ? 'مەرجەکانی ناوی بەکارهێنەر'
                    : locale.isArabic
                        ? 'شروط اسم المستخدم'
                        : 'Username rules',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: allOk ? Colors.green.shade700 : Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _RuleRow(ok: hasMin, label: locale.isKurdish ? 'کەمترین ٣ پیت' : locale.isArabic ? 'الحد الأدنى 3 أحرف' : 'At least 3 characters'),
          _RuleRow(ok: hasMax, label: locale.isKurdish ? 'زۆرترین ٢٠ پیت' : locale.isArabic ? 'الحد الأقصى 20 حرفاً' : 'Max 20 characters'),
          _RuleRow(ok: hasLetter, label: locale.isKurdish ? 'کەمترین یەک پیت (a-z)' : locale.isArabic ? 'حرف واحد على الأقل (a-z)' : 'At least one letter (a-z)'),
          _RuleRow(ok: hasNumber, label: locale.isKurdish ? 'کەمترین یەک ژمارە (0-9)' : locale.isArabic ? 'رقم واحد على الأقل (0-9)' : 'At least one number (0-9)'),
          _RuleRow(ok: hasSymbol, label: locale.isKurdish ? 'کەمترین یەک _ یان . (نموونە: kurd_01)' : locale.isArabic ? 'رمز واحد _ أو . (مثال: kurd_01)' : 'One symbol _ or . (e.g. kurd_01)'),
          _RuleRow(ok: noSpaces && hasValidChars, label: locale.isKurdish ? 'بێ بۆشایی' : locale.isArabic ? 'بدون مسافات' : 'No spaces'),
          if (allOk) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check, size: 12, color: Colors.green),
                  const SizedBox(width: 4),
                  Text(
                    '@$username',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  final bool ok;
  final String label;
  const _RuleRow({required this.ok, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 14,
            color: ok ? Colors.green : Colors.grey.shade400,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: ok ? Colors.green.shade700 : Colors.grey.shade500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
