import 'package:flutter/material.dart';
import '../../../core/widgets/video_player_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../bookmarks/bookmark_service.dart';
import '../../chat/screens/chat_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  final String courseId;
  const CourseDetailScreen({super.key, required this.courseId});
  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  bool _isEnrolled = false;
  bool _isLoading = false;
  bool _isBookmarked = false;

  String toArabicNumerals(dynamic number) {
    const western = ["0","1","2","3","4","5","6","7","8","9"];
    const arabic  = ["٠","١","٢","٣","٤","٥","٦","٧","٨","٩"];
    var s = number.toString();
    for (var i = 0; i < western.length; i++) s = s.replaceAll(western[i], arabic[i]);
    return s;
  }

  String _translateCategory(String cat, LocaleProvider locale) {
    final Map<String, Map<String, String>> cats = {
      'computer':   {'ku': 'کۆمپیووتەر', 'ar': 'حاسوب',   'en': 'Computer'},
      'business':   {'ku': 'بازرگانی',   'ar': 'الأعمال', 'en': 'Business'},
      'languages':  {'ku': 'زمان',       'ar': 'اللغات',  'en': 'Languages'},
      'scientific': {'ku': 'زانستی',     'ar': 'علوم',    'en': 'Scientific'},
      'arts':       {'ku': 'هونەر',      'ar': 'فنون',    'en': 'Arts'},
      'music':      {'ku': 'موزیک',      'ar': 'موسيقى',  'en': 'Music'},
      'religion':   {'ku': 'ئەیین',      'ar': 'الدين',   'en': 'Religion'},
      'health':     {'ku': 'تەندروستی',  'ar': 'الصحة',   'en': 'Health'},
      'history':    {'ku': 'مێژوو',      'ar': 'التاريخ', 'en': 'History'},
      'sports':     {'ku': 'وەرزش',      'ar': 'الرياضة', 'en': 'Sports'},
    };
    if (cats.containsKey(cat)) {
      final lang = locale.isKurdish ? 'ku' : locale.isArabic ? 'ar' : 'en';
      return cats[cat]![lang]!;
    }
    if (cat.startsWith('class_')) {
      final parts = cat.replaceFirst('class_', '').split('_');
      final num = parts[0];
      final branch = parts.length > 1 ? parts[1] : '';
      final branchKu = {'science': 'زانستی', 'literary': 'ئەدەبی', 'vocational': 'پیشەیی'};
      final branchAr = {'science': 'علمي', 'literary': 'أدبي', 'vocational': 'مهني'};
      if (locale.isKurdish) return 'پۆلی ' + num + (branch.isNotEmpty ? ' ' + (branchKu[branch] ?? branch) : '');
      if (locale.isArabic) return 'الصف ' + num + (branch.isNotEmpty ? ' ' + (branchAr[branch] ?? branch) : '');
      return 'Class ' + num + (branch.isNotEmpty ? ' ' + branch : '');
    }
    return cat;
  }

  @override
  void initState() {
    super.initState();
    _checkEnrollment();
    _checkBookmark();
  }

  Future<void> _checkBookmark() async {
    final result = await BookmarkService.isBookmarked(widget.courseId);
    if (mounted) setState(() => _isBookmarked = result);
  }

  Future<void> _checkEnrollment() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isEnrolled = false);
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('enrollments')
          .doc('${user.uid}_${widget.courseId}')
          .get();
      if (mounted) setState(() => _isEnrolled = doc.exists);
    } catch (e) {
      debugPrint('Enrollment check error: $e');
    }
  }

  Future<void> _enroll(Map<String, dynamic> data) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) { context.go('/login'); return; }
    setState(() => _isLoading = true);
    final price = data['price'] ?? 0;
    if (price > 0.0) { context.go('/payment/${widget.courseId}'); return; }
    await FirebaseFirestore.instance
        .collection('enrollments')
        .doc('${user.uid}_${widget.courseId}')
        .set({'userId': user.uid, 'courseId': widget.courseId, 'enrolledAt': FieldValue.serverTimestamp()});
    await FirebaseFirestore.instance.collection('courses').doc(widget.courseId)
        .update({'totalStudents': FieldValue.increment(1)});
    if (mounted) setState(() { _isEnrolled = true; _isLoading = false; });
  }

  Widget _buildLessonList(BuildContext context, LocaleProvider locale, List<QueryDocumentSnapshot> lessons, String? chapterId) {
    return Column(
      children: (List<QueryDocumentSnapshot>.from(lessons)..sort((a, b) {
        final aData = a.data() as Map<String, dynamic>;
        final bData = b.data() as Map<String, dynamic>;
        final aO = (aData['order'] ?? 999) is int ? aData['order'] as int : int.tryParse(aData['order'].toString()) ?? 999;
        final bO = (bData['order'] ?? 999) is int ? bData['order'] as int : int.tryParse(bData['order'].toString()) ?? 999;
        return aO.compareTo(bO);
      })).asMap().entries.map((entry) {
        final index = entry.key;
        final lessonData = entry.value.data() as Map<String, dynamic>;
        final lessonTitle = locale.isKurdish
            ? (lessonData['title_ku']?.toString().isNotEmpty == true ? lessonData['title_ku'] : lessonData['title_en'] ?? '')
            : locale.isArabic
                ? (lessonData['title_ar']?.toString().isNotEmpty == true ? lessonData['title_ar'] : lessonData['title_en'] ?? '')
                : (lessonData['title_en']?.toString().isNotEmpty == true ? lessonData['title_en'] : lessonData['title_ku'] ?? '');
        final isFree = lessonData['isFree'] ?? false;
        final duration = lessonData['duration'] ?? 0;
        final canWatch = isFree || _isEnrolled;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: ListTile(
            onTap: canWatch
                ? () => context.go('/lesson/${widget.courseId}-lesson-$index')
                : () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(locale.isKurdish ? 'تۆمار بکە بۆ تەماشاکردن' : 'Enroll to watch'))),
            leading: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: canWatch ? const Color(0xFF0061AF) : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                canWatch ? Icons.play_arrow_rounded : Icons.lock_outline_rounded,
                color: canWatch ? Colors.white : Colors.grey,
                size: 20,
              ),
            ),
            title: Text(lessonTitle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            subtitle: Row(children: [
              Icon(Icons.access_time, size: 12, color: Colors.grey.shade400),
              const SizedBox(width: 3),
              Text('$duration min', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
              if (isFree) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(4)),
                  child: Text(locale.isKurdish ? 'بەخۆرایی' : locale.isArabic ? 'مجاني' : 'Free',
                    style: TextStyle(color: Colors.green.shade700, fontSize: 10, fontWeight: FontWeight.w600)),
                ),
              ],
            ]),
            trailing: canWatch
                ? Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400)
                : null,
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      resizeToAvoidBottomInset: false,
      extendBody: true,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('courses').doc(widget.courseId).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final title = locale.isKurdish ? (data['title_ku'] ?? data['title_en'] ?? '') :
                        locale.isArabic ? (data['title_ar'] ?? data['title_en'] ?? '') :
                        (data['title_en'] ?? '');
          final description = locale.isKurdish ? (data['description_ku'] ?? data['description_en'] ?? '') :
                               locale.isArabic ? (data['description_ar'] ?? data['description_en'] ?? '') :
                               (data['description_en'] ?? '');
          final price = (data['price'] ?? 0).toDouble();
          final rating = data['rating'] ?? 0.0;
          final students = data['totalStudents'] ?? 0;
          final hours = data['totalHours'] ?? 0;
          final instructorEmail = data['instructor'] ?? '';
          final instructorId = data['instructorId'] ?? '';
          final category = data['category'] ?? '';
          final thumbnail = data['thumbnail'] ?? '';
          final headerImage = data['headerImage'] ?? thumbnail;
          final courseColor = data['courseColor'] != null ? Color(data['courseColor'] as int) : const Color(0xFF0061AF);

          return CustomScrollView(
            slivers: [
              // ── Hero Header ──
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                backgroundColor: const Color(0xFF0D1B6E),
                leading: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), borderRadius: BorderRadius.circular(12)),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                    onPressed: () => context.go('/home'),
                  ),
                ),
                actions: [
                  Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), borderRadius: BorderRadius.circular(12)),
                    child: IconButton(
                      icon: Icon(_isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: _isBookmarked ? Colors.amber : Colors.white, size: 20),
                      onPressed: () async {
                        await BookmarkService.toggleBookmark(widget.courseId, data['title_en'] ?? '');
                        await _checkBookmark();
                      },
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(top: 8, bottom: 8, right: 8),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), borderRadius: BorderRadius.circular(12)),
                    child: IconButton(
                      icon: const Icon(Icons.share_rounded, color: Colors.white, size: 20),
                      onPressed: () {},
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(fit: StackFit.expand, children: [
                    // Background
                    Container(decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [const Color(0xFF000D6B), courseColor.withOpacity(0.8)],
                      ),
                    )),
                    if (headerImage.isNotEmpty)
                      Image.network(headerImage, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox()),
                    // Dark overlay
                    Container(decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        colors: [Colors.black.withOpacity(0.2), Colors.black.withOpacity(0.7)],
                      ),
                    )),
                    // Content
                    Positioned(
                      bottom: 20, left: 20, right: 20,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        // Category badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withOpacity(0.4)),
                          ),
                          child: Text(_translateCategory(category, locale),
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 8),
                        Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, height: 1.3),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 8),
                        Row(children: [
                          const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                          Text(' $rating', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('  ($students ${locale.isKurdish ? "قوتابی" : "students"})',
                            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                          const Spacer(),
                          if (_isEnrolled) Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(20)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.check_rounded, color: Colors.white, size: 14),
                              const SizedBox(width: 4),
                              Text(locale.isKurdish ? 'تۆمارکراو' : 'Enrolled',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            ]),
                          ),
                        ]),
                      ]),
                    ),
                  ]),
                ),
              ),

              SliverToBoxAdapter(
                child: Column(children: [
                  // ── Stats Row ──
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                      _statItem(Icons.access_time_rounded, '$hours', locale.isKurdish ? 'کاتژمێر' : locale.isArabic ? 'ساعة' : 'Hours', const Color(0xFF0061AF)),
                      _vDivider(),
                      _statItem(Icons.people_rounded, '$students', locale.isKurdish ? 'قوتابی' : locale.isArabic ? 'طالب' : 'Students', const Color(0xFF0061AF)),
                      _vDivider(),
                      FutureBuilder(
                        future: instructorId.isNotEmpty
                            ? FirebaseFirestore.instance.collection('users').doc(instructorId).get()
                            : FirebaseFirestore.instance.collection('users')
                                .where('email', isEqualTo: instructorEmail).limit(1).get()
                                .then((s) => s.docs.isNotEmpty ? s.docs.first : throw Exception()),
                        builder: (context, snap) {
                          String name = instructorEmail;
                          String? photoUrl;
                          if (snap.hasData && snap.data != null) {
                            try {
                              final d = (snap.data! as DocumentSnapshot).data() as Map<String, dynamic>?;
                              name = d?['name'] ?? d?['username'] ?? instructorEmail;
                              photoUrl = d?['photoUrl'] ?? d?['photo'] ?? d?['avatar'];
                            } catch (_) {}
                          }
                          final shortName = name.length > 12 ? name.substring(0, 12) + '...' : name;
                          return Column(children: [
                            Container(
                              width: 44, height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF0061AF).withOpacity(0.1),
                                border: Border.all(color: const Color(0xFF0061AF).withOpacity(0.3), width: 2),
                              ),
                              child: photoUrl != null && photoUrl.isNotEmpty
                                  ? ClipOval(
                                      child: Image.network(
                                        photoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, color: Color(0xFF0061AF), size: 24),
                                      ),
                                    )
                                  : const Icon(Icons.person_rounded, color: Color(0xFF0061AF), size: 24),
                            ),
                            const SizedBox(height: 6),
                            Text(shortName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0061AF))),
                            Text(locale.isKurdish ? 'مامۆستا' : locale.isArabic ? 'المدرب' : 'Instructor',
                              style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                          ]);
                        },
                      ),
                    ]),
                  ),
                  const SizedBox(height: 8),

                  // ── Description ──
                  if (description.isNotEmpty) ...[
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _sectionTitle(locale.isKurdish ? 'وەسف' : locale.isArabic ? 'الوصف' : 'Description', const Color(0xFF0061AF)),
                        const SizedBox(height: 10),
                        Text(description, style: TextStyle(fontSize: 14, height: 1.7, color: Colors.grey.shade700)),
                      ]),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // ── What you'll learn ──
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _sectionTitle(locale.tr('what_learn'), Colors.green),
                      const SizedBox(height: 12),
                      ...[
                        locale.isKurdish ? 'پرۆژەی ڕاستەقینە دروست بکە' : locale.isArabic ? 'بناء مشاريع حقيقية' : 'Build real world projects',
                        locale.isKurdish ? 'بنەماکان فێربە' : locale.isArabic ? 'إتقان المفاهيم الأساسية' : 'Master core concepts',
                        locale.isKurdish ? 'بڕوانامە وەربگرە' : locale.isArabic ? 'احصل على شهادة' : 'Get a certificate',
                        locale.isKurdish ? 'دەستڕاگەیشتنی تەواو' : locale.isArabic ? 'وصول مدى الحياة' : 'Lifetime access',
                      ].map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(children: [
                          Container(width: 28, height: 28,
                            decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                            child: Icon(Icons.check_rounded, color: Colors.green.shade600, size: 16)),
                          const SizedBox(width: 10),
                          Expanded(child: Text(item, style: const TextStyle(fontSize: 14))),
                        ]),
                      )).toList(),
                    ]),
                  ),
                  const SizedBox(height: 8),

                  // ── Curriculum ──
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _sectionTitle(locale.tr('curriculum'), Colors.orange),
                      const SizedBox(height: 12),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('courses').doc(widget.courseId).collection('chapters').snapshots(),
                        builder: (context, chapterSnap) {
                          final chapters = (chapterSnap.data?.docs ?? [])..sort((a,b) =>
                            ((a.data() as Map)['order'] ?? 0).compareTo((b.data() as Map)['order'] ?? 0));
                          if (chapters.isEmpty) {
                            return StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance.collection('courses').doc(widget.courseId).collection('lessons').snapshots(),
                              builder: (context, lessonSnap) {
                                if (!lessonSnap.hasData) return const CircularProgressIndicator();
                                if (lessonSnap.data!.docs.isEmpty) return Text(locale.tr('no_lessons'),
                                  style: TextStyle(color: Colors.grey.shade400));
                                // Show under default chapter
                                return Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Colors.grey.shade100),
                                  ),
                                  child: Theme(
                                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                    child: ExpansionTile(
                                      initiallyExpanded: true,
                                      tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                      leading: Container(
                                        width: 36, height: 36,
                                        decoration: BoxDecoration(color: const Color(0xFF0061AF), borderRadius: BorderRadius.circular(10)),
                                        child: const Center(child: Text('1', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                                      ),
                                      title: Text(
                                        locale.isKurdish ? 'وانەکان' : locale.isArabic ? 'الدروس' : 'Lessons',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      subtitle: Text(lessonSnap.data!.docs.where((d) => true).length.toString() + ' ' + (locale.isKurdish ? 'وانە' : locale.isArabic ? 'درس' : 'lessons'),
                                        style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                                      trailing: Icon(Icons.keyboard_arrow_down_rounded, color: const Color(0xFF0061AF)),
                                      children: [Padding(
                                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                                        child: _buildLessonList(context, locale, lessonSnap.data!.docs, null))],
                                    ),
                                  ),
                                );
                              },
                            );
                          }
                          return Column(
                            children: [
                              // Direct lessons (no chapterId or empty chapterId)
                              StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('courses').doc(widget.courseId)
                                    .collection('lessons')
                                    .snapshots(),
                                builder: (context, directSnap) {
                                  final directLessons = (directSnap.data?.docs ?? []).where((d) {
                                    final chId = (d.data() as Map<String, dynamic>)['chapterId'] ?? '';
                                    return chId.isEmpty;
                                  }).toList();
                                  if (directLessons.isEmpty) return const SizedBox();
                                  return Column(children: [
                                    _buildLessonList(context, locale, directLessons, null),
                                    const SizedBox(height: 8),
                                  ]);
                                },
                              ),
                              // Chapter lessons
                              ...chapters.map((chapterDoc) {
                              final chData = chapterDoc.data() as Map<String, dynamic>;
                              final chName = locale.isKurdish ? chData['name_ku'] ?? chData['name_en'] ?? '' :
                                             locale.isArabic ? chData['name_ar'] ?? chData['name_en'] ?? '' :
                                             chData['name_en'] ?? chData['name_ku'] ?? '';
                              return StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance.collection('courses').doc(widget.courseId)
                                    .collection('lessons').snapshots(),
                                builder: (context, lessonSnap) {
                                  final lessons = lessonSnap.data?.docs ?? [];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: Colors.grey.shade100),
                                    ),
                                    child: Theme(
                                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                      child: ExpansionTile(
                                        initiallyExpanded: true,
                                        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                        leading: Container(
                                          width: 36, height: 36,
                                          decoration: BoxDecoration(color: const Color(0xFF0061AF), borderRadius: BorderRadius.circular(10)),
                                          child: Center(child: Text((chData['order'] ?? 1).toString(),
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                                        ),
                                        title: Text(chName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        subtitle: Text(lessons.length.toString() + ' ' + (locale.isKurdish ? 'وانە' : locale.isArabic ? 'درس' : 'lessons'),
                                          style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                                        trailing: Icon(Icons.keyboard_arrow_down_rounded, color: const Color(0xFF0061AF)),
                                        children: lessons.isEmpty
                                            ? [Padding(padding: const EdgeInsets.all(12),
                                                child: Text(locale.isKurdish ? 'هیچ وانەیەک نییە' : 'No lessons',
                                                  style: TextStyle(color: Colors.grey.shade400)))]
                                            : [Padding(
                                                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                                                child: _buildLessonList(context, locale, lessons, chapterDoc.id))],
                                      ),
                                    ),
                                  );
                                },
                              );
                            }).toList(),
                            ],
                          );
                        },
                      ),
                    ]),
                  ),
                  const SizedBox(height: 120),
                ]),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('courses').doc(widget.courseId).snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final price = (data['price'] ?? 0).toDouble();
          final locale = context.watch<LocaleProvider>();
          return Container(
            height: 80,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -2))],
            ),
            child: Row(
              children: [
                // Price
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Price', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                    Text(
                      price == 0.0 ? 'Free' : '${price.toInt()} IQD',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: price == 0.0 ? Colors.green : const Color(0xFF0061AF),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                // Button
                Expanded(
                  child: _isEnrolled
                      ? ElevatedButton.icon(
                          onPressed: () => context.go('/home'),
                          icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                          label: Text(
                            locale.isKurdish ? 'بەردەوام بە' : locale.isArabic ? 'متابعة' : 'Continue',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            minimumSize: const Size(double.infinity, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        )
                      : ElevatedButton(
                          onPressed: _isLoading ? null : () => _enroll(data),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0061AF),
                            minimumSize: const Size(double.infinity, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isLoading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : Text(
                                  locale.isKurdish ? 'تۆمارببە ئێستا' : locale.isArabic ? 'سجّل الآن' : 'Enroll Now',
                                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statItem(IconData icon, String value, String label, Color color) {
    const brandColor = Color(0xFF0061AF);
    return Column(children: [
      Container(width: 44, height: 44,
        decoration: BoxDecoration(color: brandColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: brandColor, size: 22)),
      const SizedBox(height: 6),
      Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0061AF))),
      Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
    ]);
  }

  Widget _vDivider() => Container(width: 1, height: 50, color: Colors.grey.shade100);

  Widget _sectionTitle(String title, Color color) {
    return Row(children: [
      Container(width: 4, height: 20, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
    ]);
  }

  Widget _infoItem(IconData icon, String value, String label) {
    return Column(children: [
      Icon(icon, color: const Color(0xFF0061AF), size: 20),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
    ]);
  }
}
