import '../../../core/utils/number_utils.dart';
import 'package:flutter/material.dart';
import '../widgets/instructors_section.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCategory = '';

  // Category translations dictionary
  // General categories
  static const Map<String, Map<String, String>> _catDict = {
    'computer':   {'ku': 'کۆمپیووتەر',  'en': 'Computer',   'ar': 'حاسوب'},
    'business':   {'ku': 'بازرگانی',    'en': 'Business',   'ar': 'الأعمال'},
    'languages':  {'ku': 'زمان',        'en': 'Languages',  'ar': 'اللغات'},
    'scientific': {'ku': 'زانستی',      'en': 'Scientific', 'ar': 'علوم'},
    'arts':       {'ku': 'هونەر',       'en': 'Arts',       'ar': 'فنون'},
    'music':      {'ku': 'موزیک',       'en': 'Music',      'ar': 'موسيقى'},
    'religion':   {'ku': 'ئەیین',       'en': 'Religion',   'ar': 'الدين'},
    'health':     {'ku': 'تەندروستی',   'en': 'Health',     'ar': 'الصحة'},
    'history':    {'ku': 'مێژوو',       'en': 'History',    'ar': 'التاريخ'},
    'sports':     {'ku': 'وەرزش',       'en': 'Sports',     'ar': 'الرياضة'},
    // School classes
    'class_1':    {'ku': 'پۆلی ١',      'en': 'Class 1',    'ar': 'الصف ١'},
    'class_2':    {'ku': 'پۆلی ٢',      'en': 'Class 2',    'ar': 'الصف ٢'},
    'class_3':    {'ku': 'پۆلی ٣',      'en': 'Class 3',    'ar': 'الصف ٣'},
    'class_4':    {'ku': 'پۆلی ٤',      'en': 'Class 4',    'ar': 'الصف ٤'},
    'class_5':    {'ku': 'پۆلی ٥',      'en': 'Class 5',    'ar': 'الصف ٥'},
    'class_6':    {'ku': 'پۆلی ٦',      'en': 'Class 6',    'ar': 'الصف ٦'},
    'class_7':    {'ku': 'پۆلی ٧',      'en': 'Class 7',    'ar': 'الصف ٧'},
    'class_8':    {'ku': 'پۆلی ٨',      'en': 'Class 8',    'ar': 'الصف ٨'},
    'class_9':    {'ku': 'پۆلی ٩',      'en': 'Class 9',    'ar': 'الصف ٩'},
    'class_10':   {'ku': 'پۆلی ١٠',     'en': 'Class 10',   'ar': 'الصف ١٠'},
    'class_11':   {'ku': 'پۆلی ١١',     'en': 'Class 11',   'ar': 'الصف ١١'},
    'class_12':   {'ku': 'پۆلی ١٢',     'en': 'Class 12',   'ar': 'الصف ١٢'},
    'class_10_science':    {'ku': 'پۆلی ١٠ زانستی', 'en': 'Class 10 Science',   'ar': 'الصف ١٠ علمي'},
    'class_10_literary':   {'ku': 'پۆلی ١٠ ئەدەبی', 'en': 'Class 10 Literary',  'ar': 'الصف ١٠ أدبي'},
    'class_10_vocational': {'ku': 'پۆلی ١٠ پیشەیی', 'en': 'Class 10 Vocational','ar': 'الصف ١٠ مهني'},
    'class_11_science':    {'ku': 'پۆلی ١١ زانستی', 'en': 'Class 11 Science',   'ar': 'الصف ١١ علمي'},
    'class_11_literary':   {'ku': 'پۆلی ١١ ئەدەبی', 'en': 'Class 11 Literary',  'ar': 'الصف ١١ أدبي'},
    'class_11_vocational': {'ku': 'پۆلی ١١ پیشەیی', 'en': 'Class 11 Vocational','ar': 'الصف ١١ مهني'},
    'class_12_science':    {'ku': 'پۆلی ١٢ زانستی', 'en': 'Class 12 Science',   'ar': 'الصف ١٢ علمي'},
    'class_12_literary':   {'ku': 'پۆلی ١٢ ئەدەبی', 'en': 'Class 12 Literary',  'ar': 'الصف ١٢ أدبي'},
    'class_12_vocational': {'ku': 'پۆلی ١٢ پیشەیی', 'en': 'Class 12 Vocational','ar': 'الصف ١٢ مهني'},
  };

  // Category data from Firestore (includes custom translations)
  final Map<String, Map<String, String>> _catTranslations = {};

  String _translateCategory(String cat, LocaleProvider locale) {
    if (_catDict.containsKey(cat)) {
      final lang = locale.isKurdish ? 'ku' : locale.isArabic ? 'ar' : 'en';
      return _catDict[cat]![lang] ?? cat;
    }
    if (_catTranslations.containsKey(cat)) {
      final lang = locale.isArabic ? 'ar' : 'en';
      return _catTranslations[cat]![lang] ?? cat;
    }
    if (cat.startsWith('class_')) {
      final parts = cat.replaceFirst('class_', '').split('_');
      final num = parts[0];
      final branch = parts.length > 1 ? parts[1] : '';
      final branchKu = <String,String>{'science': 'زانستی', 'literary': 'ئەدەبی', 'vocational': 'پیشەیی'};
      final branchAr = <String,String>{'science': 'علمي', 'literary': 'أدبي', 'vocational': 'مهني'};
      if (locale.isKurdish) {
        return 'پۆلی ' + num + (branch.isNotEmpty ? ' ' + (branchKu[branch] ?? branch) : '');
      }
      if (locale.isArabic) {
        return 'الصف ' + num + (branch.isNotEmpty ? ' ' + (branchAr[branch] ?? branch) : '');
      }
      return 'Class ' + num + (branch.isNotEmpty ? ' ' + branch : '');
    }
    return cat;
  }

  String _translateCategoryOld(String cat, LocaleProvider locale) {
    if (locale.isKurdish) return cat;
    final lang = locale.isArabic ? 'ar' : 'en';
    if (_catTranslations[cat] != null) {
      return _catTranslations[cat]![lang] ?? cat;
    }
    // Fall back to dictionary
    return _catDict[cat]?[lang] ?? cat;
  }
  int _currentIndex = 0;

  String toArabicNumerals(dynamic number) {
    const western = ["0","1","2","3","4","5","6","7","8","9"];
    const arabic  = ["٠","١","٢","٣","٤","٥","٦","٧","٨","٩"];
    var s = number.toString();
    for (var i = 0; i < western.length; i++) {
      s = s.replaceAll(western[i], arabic[i]);
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1B6E),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0D1B6E), Color(0xFF1A3A8F)],
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
        actionsIconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () async {
            final locale = context.read<LocaleProvider>();
            final confirm = await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                title: Row(children: [
                  const Icon(Icons.logout, color: Colors.red),
                  const SizedBox(width: 8),
                  Text(locale.isKurdish ? 'چوونەدەرەوە' : locale.isArabic ? 'تسجيل الخروج' : 'Logout'),
                ]),
                content: Text(
                  locale.isKurdish ? 'دڵنیایت کە دەتەوێت چوونەدەرەوە بکەیت؟' : locale.isArabic ? 'هل أنت متأكد أنك تريد تسجيل الخروج؟' : 'Are you sure you want to logout?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(locale.isKurdish ? 'نەخێر' : locale.isArabic ? 'لا' : 'Cancel'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(locale.isKurdish ? 'بەڵێ، دەرببە' : locale.isArabic ? 'نعم، اخرج' : 'Yes, Logout',
                      style: const TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
            if (confirm == true && context.mounted) {
              await FirebaseAuth.instance.signOut();
              context.go('/login');
            }
          },
        ),
        title: _AnimatedTitle(text: locale.tr('app_name')),
        actions: [
          // Leaderboard - admin only
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser?.uid)
                .snapshots(),
            builder: (context, snap) {
              final role = (snap.data?.data() as Map<String, dynamic>?)?['role'] ?? '';
              if (role != 'admin') return const SizedBox();
              return IconButton(
                icon: const Icon(Icons.emoji_events),
                onPressed: () => context.go('/leaderboard'),
                tooltip: 'خشتەی باشترینەکان',
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.bookmark_outline),
            onPressed: () => context.go('/bookmarks', extra: 'home'),
            tooltip: 'پاراستووەکانم',
          ),
          IconButton(
            icon: const Icon(Icons.chat_outlined),
            onPressed: () => context.go('/chat', extra: 'home'),
            tooltip: 'چات',
          ),
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.go('/search'),
          ),
          // Notification bell with badge
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .where('userId', isEqualTo: user?.uid)
                .where('isRead', isEqualTo: false)
                .snapshots(),
            builder: (context, snapshot) {
              final unread = snapshot.data?.docs.length ?? 0;
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () => context.go('/notifications'),
                  ),
                  if (unread > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            unread > 9 ? '9+' : '$unread',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${locale.tr('welcome')} 👋',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FutureBuilder<DocumentSnapshot>(
                    future: user != null
                        ? FirebaseFirestore.instance.collection('users').doc(user.uid).get()
                        : null,
                    builder: (context, snap) {
                      String displayName = user?.displayName ?? user?.email ?? '';
                      if (snap.hasData && snap.data!.exists) {
                        final data = snap.data!.data() as Map<String, dynamic>;
                        final name = data['name']?.toString() ?? '';
                        final username = data['username']?.toString() ?? '';
                        displayName = name.isNotEmpty ? name : username.isNotEmpty ? '@\$username' : user?.email ?? '';
                      }
                      return Text(
                        displayName,
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => context.go('/search'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search,
                              color: Colors.white70),
                          const SizedBox(width: 8),
                          Text(locale.isKurdish ? 'گەڕان' : locale.isArabic ? 'بحث' : 'Search',
                              style: const TextStyle(
                                  color: Colors.white70)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Categories
            Text(locale.isKurdish ? 'پۆلەکان' : locale.isArabic ? 'الفئات' : 'Categories',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('courses').snapshots(),
              builder: (context, catSnap) {
                final cats = <String>[locale.tr('all')];
                if (catSnap.hasData) {
                  for (final doc in catSnap.data!.docs) {
                    final d = doc.data() as Map<String, dynamic>;
                    final c = d['category'] ?? '';
                    if (c.toString().isNotEmpty && !cats.contains(c.toString())) {
                      cats.add(c.toString());
                      // Store custom translations if available
                      if (d['category_en'] != null && d['category_en'].toString().isNotEmpty) {
                        _catTranslations[c.toString()] = {
                          'en': d['category_en'].toString(),
                          'ar': d['category_ar']?.toString() ?? c.toString(),
                        };
                      }
                    }
                  }
                }
                return SizedBox(
                  height: 45,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: cats.map((cat) {
                      final displayCat = cats.indexOf(cat) == 0
                          ? locale.tr('all')
                          : _translateCategory(cat, locale);
                      return Container(
                        margin: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(displayCat),
                          selected: _selectedCategory.isEmpty || _selectedCategory == locale.tr('all')
                              ? cats.indexOf(cat) == 0
                              : cat == _selectedCategory,
                          onSelected: (_) {
                            setState(() {
                              if (cats.indexOf(cat) == 0) {
                                _selectedCategory = '';
                              } else {
                                _selectedCategory = cat;
                              }
                            });
                          },
                          selectedColor: const Color(0xFF0061AF),
                          backgroundColor: Colors.grey.shade100,
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(
                            color: (_selectedCategory.isEmpty && cats.indexOf(cat) == 0) ||
                                   cat == _selectedCategory
                                ? Colors.white
                                : const Color(0xFF0061AF),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Featured Courses
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(locale.isKurdish ? 'کۆرسە تایبەتەکان' : locale.isArabic ? 'الدورات المميزة' : 'Featured Courses',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () => context.go('/search'),
                  child: Text(locale.isKurdish ? 'هەموویان ببینە' : locale.isArabic ? 'عرض الكل' : 'See All'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('courses')
                  .limit(20)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator());
                }
                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return Center(
                      child: Text(locale.tr('no_courses')));
                }
                return SizedBox(
                  height: 180,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      final doc = snapshot.data!.docs[index];
                      final data =
                          doc.data() as Map<String, dynamic>;
                      final category = data['category'] ?? '';
                      // Filter by selected category
                      if (_selectedCategory.isNotEmpty &&
                          _selectedCategory != locale.tr('all') &&
                          category != _selectedCategory) {
                        return const SizedBox.shrink();
                      }
                      final title = locale.isKurdish ? (data['title_ku'] ?? data['title_en'] ?? '') : locale.isArabic ? (data['title_ar'] ?? data['title_en'] ?? '') : (data['title_en'] ?? data['title_ku'] ?? '');
                      final price = data['price'] ?? 0;
                      final rating = data['rating'] ?? 0.0;
                      final thumbnail = data['thumbnail'] ?? '';
                      final courseColor = data['courseColor'] != null
                          ? Color(data['courseColor'] as int)
                          : [AppColors.primary, AppColors.secondary, Colors.green, Colors.orange, Colors.teal][index % 5];

                      return GestureDetector(
                        onTap: () => context.go('/course/${doc.id}'),
                        child: Container(
                          width: 130, height: 170,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, 4))],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Stack(fit: StackFit.expand, children: [
                              thumbnail.isNotEmpty
                                  ? Image.network(thumbnail, fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(color: courseColor, child: const Icon(Icons.play_circle, color: Colors.white54, size: 50)))
                                  : Container(color: courseColor, child: const Icon(Icons.play_circle, color: Colors.white54, size: 50)),
                              Positioned.fill(child: Container(decoration: BoxDecoration(gradient: LinearGradient(
                                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.transparent, Colors.black.withOpacity(0.5), Colors.black.withOpacity(0.88)],
                                stops: const [0.0, 0.4, 0.7, 1.0],
                              )))),
                              Positioned(top: 10, left: 10, child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: price == 0 ? Colors.green.withOpacity(0.9) : const Color(0xFF0061AF).withOpacity(0.9),
                                  borderRadius: BorderRadius.circular(8)),
                                child: Text(
                                  price == 0
                                    ? (locale.isKurdish ? 'بەخۆرایی' : locale.isArabic ? 'مجاني' : 'Free')
                                    : locale.isKurdish
                                        ? (toArabicNumerals((price as num).toInt()) + ' د.ع')
                                        : locale.isArabic
                                            ? (toArabicNumerals((price as num).toInt()) + ' د.ع')
                                            : ((price as num).toInt().toString() + ' IQD'),
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                              )),
                              Positioned(bottom: 10, left: 10, right: 10, child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12,
                                    shadows: [Shadow(color: Colors.black54, blurRadius: 4)]), maxLines: 2, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Row(children: [
                                    ...List.generate(5, (si) => Icon(
                                      si < (rating as num).round() ? Icons.star : Icons.star_border,
                                      color: const Color(0xFFFFD700), size: 11)),
                                    const SizedBox(width: 4),
                                    Text('$rating', style: const TextStyle(color: Colors.white70, fontSize: 10)),
                                  ]),
                                ],
                              )),
                            ]),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Popular Courses
            // ===== INSTRUCTORS SECTION =====
            const InstructorsSection(),
            const SizedBox(height: 24),

            // ===== POPULAR COURSES =====
            Text(locale.isKurdish ? 'کۆرسە بەناوبانگەکان' : locale.isArabic ? 'الدورات الشائعة' : 'Popular Courses',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('courses')
                  .limit(5)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox();
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final doc = snapshot.data!.docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final category2 = data['category'] ?? '';
                    if (_selectedCategory.isNotEmpty &&
                        _selectedCategory != locale.tr('all') &&
                        category2 != _selectedCategory) {
                      return const SizedBox.shrink();
                    }
                    final category4 = data['category'] ?? '';
                    if (_selectedCategory.isNotEmpty &&
                        _selectedCategory != locale.tr('all') &&
                        category2 != _selectedCategory) {
                      return const SizedBox.shrink();
                    }
                    final title = locale.isKurdish ? (data['title_ku'] ?? data['title_en'] ?? '') : locale.isArabic ? (data['title_ar'] ?? data['title_en'] ?? '') : (data['title_en'] ?? data['title_ku'] ?? '');
                    final price = data['price'] ?? 0;
                    final rating = data['rating'] ?? 0.0;
                    final students = data['totalStudents'] ?? 0;

                    final thumbnail2 = data['thumbnail'] ?? '';
                    final courseColor2 = data['courseColor'] != null
                        ? Color(data['courseColor'] as int)
                        : AppColors.primary;
                    return GestureDetector(
                      onTap: () => context.go('/course/${doc.id}'),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(12),
                                bottomLeft: Radius.circular(12),
                              ),
                              child: Container(
                                width: 80,
                                height: 80,
                                color: courseColor2,
                                child: thumbnail2.isNotEmpty
                                    ? Image.network(
                                        thumbnail2,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.play_circle,
                                                color: Colors.white, size: 32),
                                      )
                                    : const Icon(Icons.play_circle,
                                        color: Colors.white, size: 32),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(title,
                                        style: const TextStyle(
                                            fontWeight:
                                                FontWeight.bold),
                                        maxLines: 1,
                                        overflow:
                                            TextOverflow.ellipsis),
                                    const SizedBox(height: 4),
                                    Row(children: [
                                      const Icon(Icons.star,
                                          color: Colors.amber,
                                          size: 14),
                                      Text(' $rating  ',
                                          style: const TextStyle(
                                              fontSize: 12)),
                                      Text('$students ${locale.tr("students")}',
                                          style: TextStyle(
                                              color:
                                                  Colors.grey.shade600,
                                              fontSize: 12)),
                                    ]),
                                    const SizedBox(height: 4),
                                    Text(
                                      price == 0
                                          ? locale.tr('free')
                                          : locale.isKurdish ? '${toArabicNumerals((price as num).toInt())} د.ع' : locale.isArabic ? '${toArabicNumerals((price as num).toInt())} د.ع' : '${(price as num).toInt()} IQD',
                                      style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          switch (index) {
            case 0:
              context.go('/home');
              break;
            case 1:
              context.go('/search');
              break;
            case 2:
              context.go('/my-learning');
              break;
            case 3:
              context.go('/profile');
              break;
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: locale.isKurdish ? 'ماڵەوە' : locale.isArabic ? 'الرئيسية' : 'Home',
          ),
          NavigationDestination(
            icon: const Icon(Icons.search_outlined),
            selectedIcon: const Icon(Icons.search),
            label: locale.isKurdish ? 'گەڕان' : locale.isArabic ? 'بحث' : 'Search',
          ),
          NavigationDestination(
            icon: const Icon(Icons.book_outlined),
            selectedIcon: const Icon(Icons.book),
            label: locale.isKurdish ? 'فێربوونەکەم' : locale.isArabic ? 'تعلمي' : 'My Learning',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outlined),
            selectedIcon: const Icon(Icons.person),
            label: locale.isKurdish ? 'پرۆفایل' : locale.isArabic ? 'الملف' : 'Profile',
          ),
        ],
      ),
    );
  }
  Widget _courseCardPlaceholder(Color color) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color,
            color.withOpacity(0.6),
          ],
        ),
      ),
      child: const Center(
        child: Icon(Icons.play_circle_outline,
            size: 50, color: Colors.white70),
      ),
    );
  }
}

class _AnimatedTitle extends StatefulWidget {
  final String text;
  const _AnimatedTitle({required this.text});

  @override
  State<_AnimatedTitle> createState() => _AnimatedTitleState();
}

class _AnimatedTitleState extends State<_AnimatedTitle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<int> _charCount;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _charCount = StepTween(begin: 0, end: widget.text.length)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _controller.forward();
  }

  @override
  void didUpdateWidget(_AnimatedTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _controller.reset();
      _charCount = StepTween(begin: 0, end: widget.text.length)
          .animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _charCount,
      builder: (context, _) {
        final text = widget.text.substring(0, _charCount.value);
        return Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        );
      },
    );
  }
}
