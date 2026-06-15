import '../../../core/utils/number_utils.dart';
import '../../../core/utils/number_utils.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'dart:ui' show Locale;
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});
  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with TickerProviderStateMixin {
  late AnimationController _lineCtrl;
  late AnimationController _fadeCtrl;
  late Animation<double> _lineAnim;
  late Animation<double> _fadeAnim;

  Map<String, dynamic> _appTexts = {};
  Map<String, String> _socialLinks = {};
  Map<String, String> _appStats = {'courses': '100+', 'students': '5K+', 'instructors': '50+', 'rating': '4.9'};

  Future<void> _loadStats() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('app_settings').doc('stats').get();
      if (doc.exists && mounted) {
        final data = doc.data()!;
        setState(() => _appStats = {
          'courses': data['courses'] ?? '100+',
          'students': data['students'] ?? '5K+',
          'instructors': data['instructors'] ?? '50+',
          'rating': data['rating'] ?? '4.9',
        });
      }
    } catch (e) { debugPrint('stats error: \$e'); }
  }

  Future<void> _loadSocialLinks() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('app_settings').doc('social_media').get();
      if (doc.exists && mounted) {
        final data = doc.data()!;
        setState(() => _socialLinks = {
          'facebook':  data['facebook']  ?? 'https://facebook.com',
          'instagram': data['instagram'] ?? 'https://instagram.com',
          'youtube':   data['youtube']   ?? 'https://youtube.com',
          'whatsapp':  data['whatsapp']  ?? 'https://wa.me',
          'viber':     data['viber']     ?? 'https://viber.com',
          'telegram':  data['telegram']  ?? 'https://t.me',
        });
      }
    } catch (e) { debugPrint('social links error: \$e'); }
  }

  Future<void> _loadAppTexts() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('app_settings').doc('texts').get();
      if (doc.exists && mounted) setState(() => _appTexts = doc.data()!);
    } catch (e) { debugPrint('texts error: $e'); }
  }

  @override
  void initState() {
    super.initState();
    _loadAppTexts();
    _loadSocialLinks();
    _loadStats();
    _lineCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _lineAnim = Tween<double>(begin: -1.0, end: 2.0).animate(CurvedAnimation(parent: _lineCtrl, curve: Curves.linear));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
  }

  @override
  void dispose() {
    _lineCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _showCoursesSheet(BuildContext context, LocaleProvider locale) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Text(locale.isKurdish ? 'کۆرسەکان' : locale.isArabic ? 'الدورات' : 'Courses',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('courses').limit(20).snapshots(),
              builder: (context, snap) {
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) return Center(child: Text(locale.isKurdish ? 'هیچ کۆرسێک نییە' : 'No courses'));
                return GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, childAspectRatio: 0.75, crossAxisSpacing: 10, mainAxisSpacing: 10),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    final title = locale.isKurdish ? (data['title_ku'] ?? data['title_en'] ?? '') : locale.isArabic ? (data['title_ar'] ?? data['title_en'] ?? '') : (data['title_en'] ?? '');
                    final thumbnail = data['thumbnail'] ?? '';
                    final price = data['price'] ?? 0;
                    final color = data['courseColor'] != null ? Color(data['courseColor'] as int) : const Color(0xFF0061AF);
                    final courseId = docs[i].id;
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/login');
                      },
                      child: Container(
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(fit: StackFit.expand, children: [
                            thumbnail.isNotEmpty
                                ? Image.network(thumbnail, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: color))
                                : Container(color: color),
                            Positioned.fill(child: Container(decoration: BoxDecoration(
                              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black.withOpacity(0.8)])))),
                            Positioned(top: 8, left: 8, child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(color: price == 0 ? Colors.green.withOpacity(0.9) : const Color(0xFF0061AF).withOpacity(0.9), borderRadius: BorderRadius.circular(6)),
                              child: Text(price == 0 ? (locale.isKurdish ? 'بەخۆرایی' : 'Free') : '\$price IQD',
                                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                            )),
                            Positioned(bottom: 8, left: 8, right: 8, child: Text(title,
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              maxLines: 2, overflow: TextOverflow.ellipsis)),
                          ]),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  void _showAllInstructors(BuildContext context, LocaleProvider locale) {
    final searchCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text(locale.isKurdish ? 'مامۆستایان' : locale.isArabic ? 'المدرسون' : 'Instructors',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            // Search field
            TextField(
              controller: searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: locale.isKurdish ? 'گەڕان...' : locale.isArabic ? 'بحث...' : 'Search...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF0061AF)),
                suffixIcon: searchCtrl.text.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear), onPressed: () { searchCtrl.clear(); setState(() {}); })
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
                filled: true, fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('users')
                    .where('isInstructor', isEqualTo: true)
                    .snapshots(),
                builder: (context, snap) {
                  var docs = (snap.data?.docs ?? []).where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    if (data['disabled'] == true) return false;
                    if (searchCtrl.text.isEmpty) return true;
                    final query = searchCtrl.text.trim().toLowerCase();
                    final name = (data['name'] ?? '').toString().toLowerCase();
                    final speciality = (data['speciality_ku'] ?? data['speciality_en'] ?? data['speciality_ar'] ?? data['title'] ?? '').toString().toLowerCase();
                    final email = (data['email'] ?? '').toString().toLowerCase();
                    return name.contains(query) || speciality.contains(query) || email.contains(query);
                  }).toList();
                  if (docs.isEmpty) return Center(child: Text(locale.isKurdish ? 'هیچ مامۆستایەک نەدۆزرایەوە' : 'No instructors found',
                    style: TextStyle(color: Colors.grey.shade400)));
                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, i) {
                      final data = docs[i].data() as Map<String, dynamic>;
                      final name = data['name'] ?? '';
                      final photo = data['photo'] ?? '';
                      final speciality = locale.isKurdish ? data['speciality_ku'] ?? data['title'] ?? '' : locale.isArabic ? data['speciality_ar'] ?? data['title'] ?? '' : data['speciality_en'] ?? data['title'] ?? '';
                      return GestureDetector(
                        onTap: () => _showInstructorSheet(context, locale, docs[i]),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8)],
                          ),
                          child: Row(children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
                              child: photo.isNotEmpty
                                ? Image.network(photo, width: 80, height: 80, fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(width: 80, height: 80, color: const Color(0xFF0061AF),
                                      child: Icon(Icons.person, color: Colors.white, size: 40)))
                                : Container(width: 80, height: 80, color: const Color(0xFF0061AF),
                                    child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'I',
                                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.center)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                if (speciality.isNotEmpty)
                                  Text(speciality, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                                const SizedBox(height: 4),
                                Row(children: [
                                  const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                                  Text(' ${data['rating'] ?? 5.0}', style: const TextStyle(fontSize: 12)),
                                ]),
                              ],
                            )),
                            const Padding(
                              padding: EdgeInsets.all(12),
                              child: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                            ),
                          ]),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  void _showAboutSheet(BuildContext context, LocaleProvider locale) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset('assets/images/icon.png', width: 80, height: 80, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded, size: 80, color: Color(0xFF0061AF))),
            ),
            const SizedBox(height: 16),
            Text(locale.isKurdish ? 'شیکار ئەکادیمی' : locale.isArabic ? 'أكاديمية شيكار' : 'Sheekar Academy',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(
              locale.isKurdish
                  ? 'شیکار ئەکادیمی پلاتفۆرمێکی فێرکاری ئۆنلاینە کە دەرفەتی فێربوون بە کوردی، عەرەبی و ئینگلیزی دەدات. ئامانجمان ئەوەیە کە فێربوون بۆ هەموو کەسێک بەردەست بکەین.'
                  : locale.isArabic
                      ? 'أكاديمية شيكار منصة تعليمية إلكترونية توفر فرص التعلم باللغات الكردية والعربية والإنجليزية. هدفنا جعل التعليم متاحاً للجميع.'
                      : 'Sheekar Academy is an online learning platform that provides learning opportunities in Kurdish, Arabic, and English. Our goal is to make education accessible to everyone.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.6),
            ),
            const SizedBox(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _aboutStat(_appStats['courses']!, locale.isKurdish ? 'کۆرس' : locale.isArabic ? 'دورة' : 'Courses'),
              _aboutStat(_appStats['students']!, locale.isKurdish ? 'قوتابی' : locale.isArabic ? 'طالب' : 'Students'),
              _aboutStat(_appStats['instructors']!, locale.isKurdish ? 'مامۆستا' : locale.isArabic ? 'مدرب' : 'Instructors'),
            ]),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }

  Widget _aboutStat(String num, String label) {
    return Column(children: [
      Text(num, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0061AF))),
      Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
    ]);
  }

  void _showContactSheet(BuildContext context, LocaleProvider locale) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    bool isSending = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),

              // Title
              Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: const Color(0xFF0061AF).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.headset_mic_rounded, color: Color(0xFF0061AF), size: 22),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(locale.isKurdish ? 'پەیوەندیمان پێوەبکە' : locale.isArabic ? 'تواصل معنا' : 'Contact Us',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF000D6B))),
                  Text(locale.isKurdish ? 'وەڵامت دەدەینەوە' : locale.isArabic ? 'سنرد عليك قريباً' : 'We will reply soon',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                ]),
              ]),
              const SizedBox(height: 20),



              // Name field
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  hintText: locale.isKurdish ? 'ناوت...' : locale.isArabic ? 'اسمك...' : 'Your name...',
                  prefixIcon: const Icon(Icons.person_rounded, color: Color(0xFF0061AF)),
                  filled: true,
                  fillColor: const Color(0xFFF5F7FA),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                ),
              ),
              const SizedBox(height: 10),

              // Email field
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: locale.isKurdish ? 'ئیمەیڵت...' : locale.isArabic ? 'بريدك الإلكتروني...' : 'Your email...',
                  prefixIcon: const Icon(Icons.email_rounded, color: Color(0xFF0061AF)),
                  filled: true,
                  fillColor: const Color(0xFFF5F7FA),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                ),
              ),
              const SizedBox(height: 10),

              // Message field
              TextField(
                controller: msgCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: locale.isKurdish ? 'پەیامت بنووسە...' : locale.isArabic ? 'اكتب رسالتك...' : 'Write your message...',
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 40),
                    child: Icon(Icons.message_rounded, color: Color(0xFF0061AF)),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF5F7FA),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                ),
              ),
              const SizedBox(height: 16),

              // Send button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  icon: isSending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_rounded, color: Colors.white),
                  label: Text(
                    isSending
                      ? (locale.isKurdish ? 'ناردەکرێت...' : locale.isArabic ? 'جاري الإرسال...' : 'Sending...')
                      : (locale.isKurdish ? 'ناردن' : locale.isArabic ? 'إرسال' : 'Send Message'),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  onPressed: isSending ? null : () async {
                    if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || msgCtrl.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(locale.isKurdish ? 'تکایە هەموو خانەکان پڕبکەوە' : locale.isArabic ? 'يرجى ملء جميع الحقول' : 'Please fill all fields'),
                        backgroundColor: Colors.red));
                      return;
                    }
                    setS(() => isSending = true);
                    try {
                      await FirebaseFirestore.instance.collection('contacts').add({
                        'name': nameCtrl.text.trim(),
                        'email': emailCtrl.text.trim(),
                        'message': msgCtrl.text.trim(),
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(locale.isKurdish ? '✅ پەیامەکەت نێردرا!' : locale.isArabic ? '✅ تم إرسال رسالتك!' : '✅ Message sent!'),
                          backgroundColor: Colors.green));
                      }
                    } catch (e) {
                      setS(() => isSending = false);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text('هەڵە: ' + e.toString()),
                          backgroundColor: Colors.red));
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0061AF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Social links
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _socialBtn(context, Icons.facebook_rounded, const Color(0xFF1877F2), _socialLinks['facebook'] ?? 'https://facebook.com'),
                _socialBtn(context, Icons.camera_alt_rounded, const Color(0xFFE1306C), _socialLinks['instagram'] ?? 'https://instagram.com'),
                _socialBtn(context, Icons.chat_rounded, const Color(0xFF25D366), _socialLinks['whatsapp'] ?? 'https://wa.me'),
                _socialBtn(context, Icons.send_rounded, const Color(0xFF2AABEE), _socialLinks['telegram'] ?? 'https://t.me'),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _contactItem(IconData icon, String text, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
      ]),
    );
  }

  void _showMenuSheet(BuildContext context, LocaleProvider locale) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            // Header
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/icon.png',
                  width: 44, height: 44, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(color: const Color(0xFF0061AF).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.school_rounded, color: Color(0xFF0061AF), size: 24),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(locale.isKurdish ? 'شیکار ئەکادیمی' : locale.isArabic ? 'أكاديمية شيكار' : 'Sheekar Academy',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0D1B6E))),
                Text(locale.isKurdish ? 'پلاتفۆرمی فێرکاری' : locale.isArabic ? 'منصة تعليمية' : 'Learning Platform',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ]),
            ]),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 8),
            // Menu Items
            _menuItem(context, Icons.home_rounded, locale.isKurdish ? 'پەڕەی سەرەکی' : locale.isArabic ? 'الرئيسية' : 'Home', () => Navigator.pop(context)),
            _menuItem(context, Icons.play_circle_rounded, locale.isKurdish ? 'کۆرسەکان' : locale.isArabic ? 'الدورات' : 'Courses', () {
              Navigator.pop(context);
              context.go('/search');
            }),
            _menuItem(context, Icons.people_rounded, locale.isKurdish ? 'مامۆستایان' : locale.isArabic ? 'المدرسون' : 'Instructors', () {
              Navigator.pop(context);
              _showAllInstructors(context, locale);
            }),
            _menuItem(context, Icons.info_outline_rounded, locale.isKurdish ? 'دەربارەی ئێمە' : locale.isArabic ? 'من نحن' : 'About Us', () {
              Navigator.pop(context);
              _showAboutSheet(context, locale);
            }),
            _menuItem(context, Icons.headset_mic_rounded, locale.isKurdish ? 'پەیوەندیکردن' : locale.isArabic ? 'اتصل بنا' : 'Contact', () {
              Navigator.pop(context);
              _showContactSheet(context, locale);
            }),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            // Auth buttons
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () { Navigator.pop(context); context.go('/login'); },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF0061AF)),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(child: Text(locale.isKurdish ? 'چوونەژوورەوە' : locale.isArabic ? 'تسجيل الدخول' : 'Login',
                      style: const TextStyle(color: Color(0xFF0061AF), fontWeight: FontWeight.bold))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () { Navigator.pop(context); context.go('/register'); },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0061AF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(child: Text(locale.isKurdish ? 'تۆمارکردن' : locale.isArabic ? 'إنشاء حساب' : 'Register',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            // Social Media icons only
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _socialBtn(context, Icons.facebook_rounded, const Color(0xFF1877F2), _socialLinks['facebook'] ?? 'https://facebook.com'),
                _socialBtn(context, Icons.camera_alt_rounded, const Color(0xFFE1306C), _socialLinks['instagram'] ?? 'https://instagram.com'),
                _socialBtn(context, Icons.play_circle_fill_rounded, const Color(0xFFFF0000), _socialLinks['youtube'] ?? 'https://youtube.com'),
                _socialBtn(context, Icons.chat_rounded, const Color(0xFF25D366), _socialLinks['whatsapp'] ?? 'https://wa.me'),
                _socialBtn(context, Icons.phone_in_talk_rounded, const Color(0xFF7360F2), _socialLinks['viber'] ?? 'https://viber.com'),
                _socialBtn(context, Icons.send_rounded, const Color(0xFF2AABEE), _socialLinks['telegram'] ?? 'https://t.me'),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(children: [
                Text(
                  'Programmed & Designed by Eng. Ahmed Abdullsalam Mohammed',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 3),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.phone, size: 10, color: Colors.grey.shade400),
                  const SizedBox(width: 3),
                  Text('07509549494', style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
                ]),
              ]),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
          ],
        ),
      ),
    );
  }

  Widget _socialBtn(BuildContext context, IconData icon, Color color, String url) {
    return GestureDetector(
      onTap: () async {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: 24),
      ),
    );
  }

  Widget _menuItem(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.transparent,
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFF0061AF).withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: const Color(0xFF0061AF), size: 18),
          ),
          const SizedBox(width: 14),
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF0D1B6E))),
          const Spacer(),
          Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Colors.grey.shade400),
        ]),
      ),
    );
  }

  void _showLangSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Consumer<LocaleProvider>(
        builder: (ctx, loc, __) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Text(loc.isKurdish ? 'زمان' : loc.isArabic ? 'اللغة' : 'Language',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              _langTile(ctx, loc, 'ku', 'کوردی', 'assets/images/kurdistan_flag.png', true),
              const SizedBox(height: 8),
              _langTile(ctx, loc, 'en', 'English', null, false),
              const SizedBox(height: 8),
              _langTile(ctx, loc, 'ar', 'العربية', null, false),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _langTile(BuildContext context, LocaleProvider locale, String code, String label, String? flag, bool hasFlag) {
    final isSelected = locale.locale.languageCode == code;
    return GestureDetector(
      onTap: () { locale.setLocale(Locale(code)); Navigator.pop(context); },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0061AF).withOpacity(0.08) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? const Color(0xFF0061AF) : Colors.grey.shade200, width: isSelected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            if (hasFlag && flag != null)
              ClipRRect(borderRadius: BorderRadius.circular(4),
                  child: Image.asset(flag, width: 28, height: 20, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Text('🏳', style: TextStyle(fontSize: 20))))
            else
              Text(code == 'en' ? '🇬🇧' : '🇸🇦', style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(fontSize: 15, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? const Color(0xFF0061AF) : Colors.black87)),
            const Spacer(),
            if (isSelected) const Icon(Icons.check_circle_rounded, color: Color(0xFF0061AF), size: 20),
          ],
        ),
      ),
    );
  }

  int _selectedTab = 2; // home selected by default

  Widget _buildBottomBar(BuildContext context, LocaleProvider locale) {
    final items = [
      {'icon': Icons.info_outline_rounded, 'label': locale.isKurdish ? 'دەربارە' : locale.isArabic ? 'عن التطبيق' : 'About'},
      {'icon': Icons.location_on_outlined, 'label': locale.isKurdish ? 'شوێن' : locale.isArabic ? 'الموقع' : 'Location'},
      {'icon': Icons.home_rounded, 'label': locale.isKurdish ? 'سەرەتا' : locale.isArabic ? 'الرئيسية' : 'Home'},
      {'icon': Icons.newspaper_rounded, 'label': locale.isKurdish ? 'هەواڵ' : locale.isArabic ? 'الأخبار' : 'News'},
    ];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF000D6B), Color(0xFF0061AF)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final isSelected = _selectedTab == i;
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedTab = i);
                  if (i == 2) {
                    // Home - scroll to top
                  } else if (i == 0) {
                    _showAboutSheet(context, locale);
                  } else if (i == 1) {
                    _showLocationSheet(context, locale);
                  } else if (i == 3) {
                    _showNewsSheet(context, locale);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white.withOpacity(0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(items[i]['icon'] as IconData,
                        color: isSelected ? Colors.white : Colors.white.withOpacity(0.5),
                        size: 24),
                      const SizedBox(height: 4),
                      Text(items[i]['label'] as String,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.white : Colors.white.withOpacity(0.5),
                        )),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }


  void _showLocationSheet(BuildContext context, LocaleProvider locale) {
    final mapsUrl = _appTexts['location_url']?.isNotEmpty == true ? _appTexts['location_url'] : 'geo:36.6509118,44.5203105?q=36.6509118,44.5203105(Sheekar+Academy)';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text(locale.isKurdish ? 'شوێنەکەمان' : locale.isArabic ? 'موقعنا' : 'Our Location',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            // Location card
            GestureDetector(
              onTap: () async {
                try {
                  final geoUri = Uri.parse(mapsUrl);
                  await launchUrl(geoUri, mode: LaunchMode.externalApplication);
                } catch (_) {
                  final webUri = Uri.parse('https://maps.google.com/?q=36.6509118,44.5203105');
                  await launchUrl(webUri, mode: LaunchMode.externalApplication);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF0061AF).withOpacity(0.2)),
                ),
                child: Row(children: [
                  const Icon(Icons.location_on_rounded, color: Color(0xFF0061AF), size: 28),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(locale.isKurdish ? 'هەولێر، کوردستان - شەقامی بارزانی' : locale.isArabic ? 'أربيل، كردستان - شارع البارزاني' : 'Erbil, Kurdistan - General Barzani St',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(locale.isKurdish ? '📍 کرتە بکە بۆ کردنەوەی نەخشە' : locale.isArabic ? '📍 اضغط لفتح الخريطة' : '📍 Tap to open in Google Maps',
                      style: const TextStyle(color: Color(0xFF0061AF), fontSize: 12)),
                  ])),
                  const Icon(Icons.arrow_forward_ios, color: Color(0xFF0061AF), size: 16),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            // Email
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                const Icon(Icons.email_outlined, color: Color(0xFF0061AF), size: 24),
                const SizedBox(width: 12),
                Text(_appTexts['email'] ?? 'info@sheekar.online', style: const TextStyle(fontSize: 14)),
              ]),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showNewsSheet(BuildContext context, LocaleProvider locale) {
    final iconMap = {
      'star': Icons.star_rounded, 'people': Icons.people_rounded,
      'celebration': Icons.celebration_rounded, 'school': Icons.school_rounded,
      'news': Icons.newspaper_rounded, 'info': Icons.info_rounded,
    };
    final colorMap = {
      'amber': Colors.amber, 'blue': const Color(0xFF0061AF),
      'green': Colors.green, 'red': Colors.red,
      'purple': Colors.purple, 'orange': Colors.orange,
    };
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Text(locale.isKurdish ? 'دوایین هەواڵەکان' : locale.isArabic ? 'آخر الأخبار' : 'Latest News',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('news').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) return Column(children: [
                  _newsItem(Icons.star_rounded, locale.isKurdish ? 'کۆرسی نوێ زیادکرا' : locale.isArabic ? 'تمت إضافة دورات جديدة' : 'New courses added', Colors.amber),
                  const SizedBox(height: 10),
                  _newsItem(Icons.people_rounded, locale.isKurdish ? '٥٠٠٠ قوتابی خوێند' : locale.isArabic ? '5000 طالب مسجل' : '5000 students enrolled', const Color(0xFF0061AF)),
                  const SizedBox(height: 10),
                  _newsItem(Icons.celebration_rounded, locale.isKurdish ? 'بەڵگەنامەی نوێ زیادکرا' : locale.isArabic ? 'شهادات جديدة أضيفت' : 'New certificates added', Colors.green),
                ]);
                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    final text = locale.isKurdish ? data['text_ku'] ?? '' :
                                 locale.isArabic ? data['text_ar'] ?? '' : data['text_en'] ?? '';
                    final icon = iconMap[data['icon'] ?? 'star'] ?? Icons.star_rounded;
                    final color = colorMap[data['color'] ?? 'amber'] ?? Colors.amber;
                    return _newsItem(icon, text, color);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  Widget _newsItem(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2))),
      child: Row(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: color))),
      ]),
    );
  }

  Widget _animatedLine() {
    return SizedBox(
      height: 3,
      child: AnimatedBuilder(
        animation: _lineAnim,
        builder: (ctx, _) => CustomPaint(
          size: const Size(double.infinity, 3),
          painter: _MovingLinePainter(_lineAnim.value),
        ),
      ),
    );
  }

  Widget _statItem(IconData icon, String value, String label) {
    return Column(children: [
      Icon(icon, color: const Color(0xFF0061AF), size: 24),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0061AF))),
      Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
    ]);
  }

  Widget _divider() => Container(width: 1, height: 32, color: Colors.grey.shade200);

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      bottomNavigationBar: _buildBottomBar(context, locale),
      appBar: AppBar(
        toolbarHeight: 60,
        automaticallyImplyLeading: false,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF000D6B), Color(0xFF0061AF)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 4,
            left: 8, right: 8, bottom: 8,
          ),
          child: Row(
            textDirection: TextDirection.ltr,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset('assets/images/icon.png',
                      width: 32, height: 32, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded, color: Colors.white, size: 24)),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    locale.isKurdish ? 'شیکار' : locale.isArabic ? 'شيكار' : 'Sheekar',
                    style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ],
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _showLangSheet(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.4)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.language_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 3),
                    Text(locale.isKurdish ? 'زمان' : locale.isArabic ? 'لغة' : 'Lang',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
              const SizedBox(width: 6),
              _ShakeButton(
                onTap: () => context.go('/login'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: Text(locale.isKurdish ? 'داخل' : locale.isArabic ? 'دخول' : 'Login',
                    style: const TextStyle(color: Color(0xFF0061AF), fontSize: 11, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 5),
              GestureDetector(
                onTap: () => context.go('/register'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.7), width: 1.5),
                  ),
                  child: Text(locale.isKurdish ? 'تۆمار' : locale.isArabic ? 'تسجيل' : 'Join',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => _showMenuSheet(context, locale),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: const Icon(Icons.menu_rounded, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ),
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SingleChildScrollView(
          child: Column(
            children: [
              // ===== PARTNERS MOVING STRIP =====
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('partners').snapshots(),
                builder: (context, snap) {
                  if (!snap.hasData || snap.data!.docs.isEmpty) return const SizedBox();
                  return Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: SizedBox(
                      height: 200,
                      child: _PartnerStrip(docs: snap.data!.docs),
                    ),
                  );
                },
              ),

              // ===== HERO =====
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF000D6B), Color(0xFF0061AF)],
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      locale.isKurdish ? 'فێربە لە باشترین مامۆستاکان' : locale.isArabic ? 'تعلم من أفضل المدرسين' : 'Learn from the Best Instructors',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, height: 1.3),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      locale.isKurdish ? 'زیاتر لە ١٠٠ کۆرس بە کوردی، عەرەبی و ئینگلیزی' : locale.isArabic ? 'أكثر من 100 دورة باللغات الثلاث' : 'Over 100 courses in 3 languages',
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () => context.go('/register'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                            child: Text(locale.isKurdish ? 'ئێستا دەست پێبکە' : locale.isArabic ? 'ابدأ الآن' : 'Get Started',
                              style: const TextStyle(color: Color(0xFF0061AF), fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ===== ANIMATED LINE =====
              _animatedLine(),

              // ===== STATS =====
              Container(
                color: Theme.of(context).scaffoldBackgroundColor,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _statItem(Icons.play_circle_rounded, _appStats['courses']!, locale.isKurdish ? 'کۆرس' : locale.isArabic ? 'دورة' : 'Courses'),
                    _divider(),
                    _statItem(Icons.people_rounded, _appStats['students']!, locale.isKurdish ? 'قوتابی' : locale.isArabic ? 'طالب' : 'Students'),
                    _divider(),
                    _statItem(Icons.school_rounded, _appStats['instructors']!, locale.isKurdish ? 'مامۆستا' : locale.isArabic ? 'مدرس' : 'Instructors'),
                    _divider(),
                    _statItem(Icons.star_rounded, _appStats['rating']!, locale.isKurdish ? 'ڕیتینگ' : locale.isArabic ? 'تقييم' : 'Rating'),
                  ],
                ),
              ),

              // ===== ANIMATED LINE =====
              _animatedLine(),

              // ===== ANIMATED LINE =====
              _animatedLine(),

              // ===== COURSES =====
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(locale.isKurdish ? 'کۆرسەکان' : locale.isArabic ? 'الدورات' : 'Courses',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    GestureDetector(
                      onTap: () => context.go('/login'),
                      child: Text(locale.isKurdish ? 'هەموویان' : locale.isArabic ? 'الكل' : 'See all',
                          style: const TextStyle(color: Color(0xFF0061AF), fontSize: 13)),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 200,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('courses').limit(10).snapshots(),
                  builder: (context, snap) {
                    if (!snap.hasData || snap.data!.docs.isEmpty) return Center(child: Text(locale.isKurdish ? 'هیچ کۆرسێک نییە' : 'No courses', style: TextStyle(color: Colors.grey.shade400)));
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: snap.data!.docs.length,
                      itemBuilder: (ctx, i) {
                        final data = snap.data!.docs[i].data() as Map<String, dynamic>;
                        final title = locale.isKurdish ? data['title_ku'] ?? data['title_en'] ?? '' : locale.isArabic ? data['title_ar'] ?? data['title_en'] ?? '' : data['title_en'] ?? '';
                        final thumbnail = data['thumbnail'] ?? '';
                        final price = data['price'] ?? 0;
                        final color = data['courseColor'] != null ? Color(data['courseColor'] as int) : const Color(0xFF0061AF);
                        return GestureDetector(
                          onTap: () => context.go('/login'),
                          child: Container(
                            width: 155, height: 200, margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, 4))]),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Stack(fit: StackFit.expand, children: [
                                thumbnail.isNotEmpty ? Image.network(thumbnail, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: color, child: const Icon(Icons.play_circle, color: Colors.white54, size: 50))) : Container(color: color, child: const Icon(Icons.play_circle, color: Colors.white54, size: 50)),
                                Positioned.fill(child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.transparent, Colors.black.withOpacity(0.5), Colors.black.withOpacity(0.88)], stops: const [0.0, 0.4, 0.7, 1.0])))),
                                Positioned(top: 10, left: 10, child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: price == 0 ? Colors.green.withOpacity(0.9) : const Color(0xFF0061AF).withOpacity(0.9), borderRadius: BorderRadius.circular(8)),
                                  child: Text(price == 0 ? (locale.isKurdish ? 'بەخۆرایی' : 'Free') : locale.isKurdish ? '${toArabicNumerals((price as num).toInt())} دیناری عێراقی' : locale.isArabic ? '${toArabicNumerals((price as num).toInt())} دینار العراقي' : '${(price as num).toInt()} IQD', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                )),
                                Positioned(bottom: 10, left: 10, right: 10, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12, shadows: [Shadow(color: Colors.black54, blurRadius: 4)]), maxLines: 2, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Row(children: List.generate(5, (si) => const Icon(Icons.star, color: Color(0xFFFFD700), size: 11))),
                                ])),
                              ]),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // ===== ANIMATED LINE =====
              Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: _animatedLine()),

              // ===== INSTRUCTORS =====
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(locale.isKurdish ? 'مامۆستاکان' : locale.isArabic ? 'المدرسون' : 'Instructors',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    GestureDetector(
                      onTap: () => context.go('/login'),
                      child: Text(locale.isKurdish ? 'هەموویان' : locale.isArabic ? 'الكل' : 'See all',
                          style: const TextStyle(color: Color(0xFF0061AF), fontSize: 13)),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 220,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').where('isInstructor', isEqualTo: true).limit(10).snapshots(),
                  builder: (context, snap) {
                    if (!snap.hasData) return const SizedBox();
                    final activeDocs = snap.data!.docs.where((d) {
                      final data = d.data() as Map<String, dynamic>;
                      return data['disabled'] != true;
                    }).toList();
                    if (activeDocs.isEmpty) return const SizedBox();
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: activeDocs.length,
                      itemBuilder: (ctx, i) {
                        final doc = activeDocs[i];
                        final data = doc.data() as Map<String, dynamic>;
                        final name = data['name'] ?? '';
                        final photo = data['photo'] ?? '';
                        final speciality = locale.isKurdish ? data['speciality_ku'] ?? data['title'] ?? '' : locale.isArabic ? data['speciality_ar'] ?? data['title'] ?? '' : data['speciality_en'] ?? data['title'] ?? '';
                        return GestureDetector(
                          onTap: () => _showInstructorSheet(context, locale, doc),
                          child: Container(
                            width: 160, height: 200, margin: const EdgeInsets.only(right: 14),
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, 4))]),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Stack(fit: StackFit.expand, children: [
                                photo.isNotEmpty ? Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0061AF), Color(0xFF1A71B7)], begin: Alignment.topLeft, end: Alignment.bottomRight)), child: const Icon(Icons.person, color: Colors.white54, size: 60))) : Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0061AF), Color(0xFF1A71B7)], begin: Alignment.topLeft, end: Alignment.bottomRight)), child: const Icon(Icons.person, color: Colors.white54, size: 60)),
                                Positioned.fill(child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.transparent, Colors.black.withOpacity(0.5), Colors.black.withOpacity(0.85)], stops: const [0.0, 0.4, 0.7, 1.0])))),
                                Positioned(bottom: 10, left: 10, right: 10, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                  Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, shadows: [Shadow(color: Colors.black54, blurRadius: 4)]), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  if (speciality.isNotEmpty) Text(speciality, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Row(children: List.generate(5, (si) => const Icon(Icons.star, color: Color(0xFFFFD700), size: 12))),
                                ])),
                              ]),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // ===== BOTTOM CTA =====
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: const Color(0xFF0061AF), borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 36),
                  const SizedBox(height: 10),
                  Text(locale.isKurdish ? 'ئێستا دەست پێبکە' : locale.isArabic ? 'ابدأ الآن مجاناً' : 'Start Learning Today',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(locale.isKurdish ? 'زیاتر لە ١٠٠ کۆرس بەخۆرایی' : locale.isArabic ? 'أكثر من 100 دورة مجانية' : 'Over 100 free courses',
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13)),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: GestureDetector(
                      onTap: () => context.go('/register'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                        child: Text(locale.isKurdish ? 'تۆمار بکە' : locale.isArabic ? 'سجل الآن' : 'Register Now',
                            style: const TextStyle(color: Color(0xFF0061AF), fontWeight: FontWeight.bold, fontSize: 14), textAlign: TextAlign.center),
                      ),
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: GestureDetector(
                      onTap: () => context.go('/login'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 1.5), borderRadius: BorderRadius.circular(10)),
                        child: Text(locale.isKurdish ? 'داخل بە' : locale.isArabic ? 'تسجيل دخول' : 'Login',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14), textAlign: TextAlign.center),
                      ),
                    )),
                  ]),
                ]),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerStrip extends StatefulWidget {
  final List<QueryDocumentSnapshot> docs;
  const _PartnerStrip({required this.docs});
  @override
  State<_PartnerStrip> createState() => _PartnerStripState();
}

class _PartnerStripState extends State<_PartnerStrip> {
  late ScrollController _ctrl;
  bool _running = true;

  @override
  void initState() {
    super.initState();
    _ctrl = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scroll());
  }

  void _scroll() async {
    await Future.delayed(const Duration(milliseconds: 300));
    while (_running && mounted) {
      await Future.delayed(const Duration(milliseconds: 16));
      if (!mounted || !_ctrl.hasClients) continue;
      final max = _ctrl.position.maxScrollExtent;
      if (max <= 0) continue;
      final next = _ctrl.offset + 1.0;
      if (next >= max / 3) {
        _ctrl.jumpTo(0);
      } else {
        _ctrl.jumpTo(next);
      }
    }
  }

  @override
  void dispose() {
    _running = false;
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tripled = [...widget.docs, ...widget.docs, ...widget.docs];
    return ListView.builder(
      controller: _ctrl,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: tripled.length,
      itemBuilder: (ctx, i) {
        final data = tripled[i].data() as Map<String, dynamic>;
        final url = (data['imageUrl'] ?? data['image_url'] ?? data['url'] ?? '').toString();
        return GestureDetector(
          onTap: () => showDialog(
            context: context,
            barrierColor: Colors.black87,
            builder: (_) => Dialog(
              backgroundColor: Colors.transparent,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 400),
                curve: Curves.elasticOut,
                builder: (c, val, child) => Transform.scale(scale: val, child: child),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(url, fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white, size: 60)),
                ),
              ),
            ),
          ),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            width: 220,
            height: 160,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.network(
                url,
                width: 220,
                height: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFF0061AF).withOpacity(0.1),
                  child: const Icon(Icons.business_rounded, color: Color(0xFF0061AF), size: 40)),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PartnerPeekSlider extends StatefulWidget {
  final List<QueryDocumentSnapshot> docs;
  const _PartnerPeekSlider({required this.docs});
  @override
  State<_PartnerPeekSlider> createState() => _PartnerPeekSliderState();
}

class _PartnerPeekSliderState extends State<_PartnerPeekSlider> {
  int _current = 0;
  bool _running = true;

  @override
  void initState() {
    super.initState();
    _autoSlide();
  }

  void _autoSlide() async {
    while (_running && mounted) {
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted || !_running) break;
      setState(() => _current = (_current + 1) % widget.docs.length);
    }
  }

  @override
  void dispose() {
    _running = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docs = widget.docs;
    if (docs.isEmpty) return const SizedBox();
    final prev = (_current - 1 + docs.length) % docs.length;
    final next = (_current + 1) % docs.length;
    final showPeek = docs.length > 1;

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        if (d.primaryVelocity! < -200) setState(() => _current = next);
        else if (d.primaryVelocity! > 200) setState(() => _current = prev);
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background color
          Container(color: const Color(0xFFEEF5FF)),
          // Prev peek
          if (showPeek) Positioned(
            left: 8,
            child: Opacity(
              opacity: 0.5,
              child: Transform.scale(scale: 0.85,
                child: _partnerCard(docs[prev], 'prev')),
            ),
          ),
          // Next peek
          if (showPeek) Positioned(
            right: 8,
            child: Opacity(
              opacity: 0.5,
              child: Transform.scale(scale: 0.85,
                child: _partnerCard(docs[next], 'next')),
            ),
          ),
          // Main center card
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.92, end: 1.0).animate(
                    CurvedAnimation(parent: anim, curve: Curves.easeOut)),
                child: child,
              ),
            ),
            child: GestureDetector(
              key: ValueKey(_current),
              onTap: () => showDialog(
                context: context,
                barrierColor: Colors.black87,
                builder: (_) => Dialog(
                  backgroundColor: Colors.transparent,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.elasticOut,
                    builder: (c, val, child) => Transform.scale(scale: val, child: child),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.network(
                        (docs[_current].data() as Map<String, dynamic>)['imageUrl'] ?? '',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              child: _partnerCard(docs[_current], 'main'),
            ),
          ),
          // Dots
          Positioned(
            bottom: 10,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(docs.length, (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _current ? 20 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == _current ? const Color(0xFF0061AF) : const Color(0xFF0061AF).withOpacity(0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _partnerCard(QueryDocumentSnapshot doc, String tag) {
    final data = doc.data() as Map<String, dynamic>;
    // Try both field names
    final url = (data['imageUrl'] ?? data['image_url'] ?? data['url'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 52, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0061AF).withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: url.isEmpty
          ? Container(
              color: const Color(0xFF0061AF).withOpacity(0.1),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.image_not_supported_rounded, color: Color(0xFF0061AF), size: 40),
                const SizedBox(height: 8),
                Text('No image', style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
              ]))
          : Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  url,
                  fit: BoxFit.cover,
                  headers: const {
                    'Access-Control-Allow-Origin': '*',
                    'Cache-Control': 'no-cache',
                  },
                  loadingBuilder: (ctx, child, progress) => progress == null
                    ? child
                    : Container(color: const Color(0xFFEEF5FF),
                        child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
                  errorBuilder: (_, e, __) => Container(
                    color: const Color(0xFF0061AF).withOpacity(0.1),
                    child: const Icon(Icons.broken_image_rounded, color: Color(0xFF0061AF), size: 40)),
                ),
                Positioned(top: 0, left: 0, right: 0,
                    child: Container(height: 3, color: const Color(0xFFFFD700))),
              ],
            ),
      ),
    );
  }
}

  void _showInstructorSheet(BuildContext context, LocaleProvider locale, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final name = data['name'] ?? '';
    final photo = data['photo'] ?? '';
    final bio = locale.isKurdish ? data['bio_ku'] ?? data['bio'] ?? '' : locale.isArabic ? data['bio_ar'] ?? data['bio'] ?? '' : data['bio_en'] ?? data['bio'] ?? '';
    final speciality = locale.isKurdish ? data['speciality_ku'] ?? data['title'] ?? '' : locale.isArabic ? data['speciality_ar'] ?? data['title'] ?? '' : data['speciality_en'] ?? data['title'] ?? '';
    final rating = data['rating'] ?? 4.9;
    final students = data['students'] ?? 0;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(children: [
          Container(width: 40, height: 4, margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          Expanded(
            child: SingleChildScrollView(
              child: Column(children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF000D6B), Color(0xFF0061AF)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Column(children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                      child: photo.isEmpty ? const Icon(Icons.person, color: Colors.white, size: 50) : null,
                    ),
                    const SizedBox(height: 12),
                    Text(name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    if (speciality.isNotEmpty)
                      Text(speciality, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14)),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      _infoChip(Icons.star_rounded, '$rating', Colors.amber),
                      const SizedBox(width: 12),
                      _infoChip(Icons.people_rounded, '$students', Colors.white),
                    ]),
                  ]),
                ),
                if (bio.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(locale.isKurdish ? 'دەربارەی مامۆستا' : locale.isArabic ? 'نبذة عن المدرس' : 'About Instructor',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(bio, style: TextStyle(color: Colors.grey.shade600, fontSize: 14, height: 1.6)),
                    ]),
                  ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SizedBox(
                    width: double.infinity, height: 50,
                    child: ElevatedButton(
                      onPressed: () { Navigator.pop(ctx); context.go('/login'); },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0061AF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        locale.isKurdish ? 'کۆرسەکانی ببینە' : locale.isArabic ? 'عرض الدورات' : 'View Courses',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _infoChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
      ]),
    );
  }

class _PartnerScroll extends StatefulWidget {
  final List<QueryDocumentSnapshot> docs;
  const _PartnerScroll({required this.docs});
  @override
  State<_PartnerScroll> createState() => _PartnerScrollState();
}

class _PartnerScrollState extends State<_PartnerScroll>
    with SingleTickerProviderStateMixin {
  late ScrollController _ctrl;
  late AnimationController _anim;
  double _offset = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = ScrollController();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(_onTick)..repeat();
  }

  void _onTick() {
    if (!_ctrl.hasClients) return;
    final max = _ctrl.position.maxScrollExtent;
    if (max <= 0) return;
    _offset += 0.8;
    if (_offset >= max / 3) _offset = 0;
    _ctrl.jumpTo(_offset);
  }

  @override
  void dispose() {
    _anim.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Triple docs for seamless infinite loop
    final tripled = [
      ...widget.docs,
      ...widget.docs,
      ...widget.docs,
    ];
    return ListView.builder(
      controller: _ctrl,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      itemCount: tripled.length,
      itemBuilder: (ctx, i) {
        final data = tripled[i].data() as Map<String, dynamic>;
        final url = data['imageUrl'] ?? '';
        return GestureDetector(
          onTap: () {
            showDialog(
              context: ctx,
              barrierColor: Colors.black87,
              builder: (_) => Dialog(
                backgroundColor: Colors.transparent,
                elevation: 0,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.elasticOut,
                  builder: (c, val, child) => Transform.scale(scale: val, child: child),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: InteractiveViewer(
                          child: Image.network(url, fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white, size: 60)),
                        ),
                      ),
                      Positioned(
                        top: 8, right: 8,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(_),
                          child: Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close, color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          child: Hero(
            tag: 'partner_' + i.toString(),
            child: Container(
              width: 150,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.business_rounded,
                        color: Color(0xFF0061AF),
                        size: 36),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ShakeButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const _ShakeButton({required this.child, required this.onTap});
  @override
  State<_ShakeButton> createState() => _ShakeButtonState();
}

class _ShakeButtonState extends State<_ShakeButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _shake;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500))..repeat();
    _shake = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -6), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -6, end: 6), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6, end: -6), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6, end: 6), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6, end: 0), weight: 1),
      TweenSequenceItem(tween: ConstantTween(0), weight: 12),
    ]).animate(_ctrl);
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 2),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 16),
    ]).animate(_ctrl);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (ctx, child) => Transform.translate(
          offset: Offset(_shake.value, 0),
          child: Transform.scale(scale: _scale.value, child: child),
        ),
        child: widget.child,
      ),
    );
  }
}

class _MovingLinePainter extends CustomPainter {
  final double progress;
  _MovingLinePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.transparent, const Color(0xFF0061AF), const Color(0xFF1A71B7), const Color(0xFF0061AF), Colors.transparent],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
      ).createShader(Rect.fromLTWH(size.width * (progress - 0.5), 0, size.width, size.height))
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), paint);
  }

  @override
  bool shouldRepaint(_MovingLinePainter old) => old.progress != progress;
}
