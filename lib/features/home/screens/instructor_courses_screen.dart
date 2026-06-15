import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class InstructorCoursesScreen extends StatefulWidget {
  final String instructorId;
  const InstructorCoursesScreen({super.key, required this.instructorId});

  @override
  State<InstructorCoursesScreen> createState() => _InstructorCoursesScreenState();
}

class _InstructorCoursesScreenState extends State<InstructorCoursesScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(widget.instructorId).get(),
        builder: (context, userSnap) {
          final u = userSnap.data?.data() as Map<String, dynamic>? ?? {};
          final name = u['name'] ?? '';
          final photo = u['photo'] ?? '';
          final email = u['email'] ?? '';
          final bio = locale.isKurdish ? u['bio_ku'] ?? u['bio'] ?? ''
              : locale.isArabic ? u['bio_ar'] ?? u['bio'] ?? ''
              : u['bio_en'] ?? u['bio'] ?? '';
          final speciality = locale.isKurdish ? u['speciality_ku'] ?? u['title'] ?? ''
              : locale.isArabic ? u['speciality_ar'] ?? u['title'] ?? ''
              : u['speciality_en'] ?? u['title'] ?? '';
          final phone = u['phone'] ?? '';

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('courses').snapshots(),
            builder: (context, courseSnap) {
              final courses = courseSnap.data?.docs.where((d) {
                final dd = d.data() as Map<String, dynamic>;
                return dd['instructorId'] == widget.instructorId ||
                    dd['instructor'] == widget.instructorId ||
                    dd['instructor'] == email;
              }).toList() ?? [];

              int totalStudents = 0;
              for (final doc in courses) {
                final d = doc.data() as Map<String, dynamic>;
                totalStudents += (d['totalStudents'] ?? 0) as int;
              }

              return FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          children: [
                            // Gradient header - full photo centered
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF000D6B),
                                    Color(0xFF000074),
                                    Color(0xFF0080C2),
                                  ],
                                ),
                              ),
                              padding: const EdgeInsets.fromLTRB(20, 50, 20, 28),
                              child: Column(
                                children: [
                                  // Back button top left
                                  Align(
                                    alignment: AlignmentDirectional.topStart,
                                    child: GestureDetector(
                                      onTap: () => context.go('/home'),
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.15),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.arrow_back,
                                            color: Colors.white, size: 20),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  // Large centered profile photo
                                  TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0.0, end: 1.0),
                                    duration: const Duration(milliseconds: 800),
                                    curve: Curves.elasticOut,
                                    builder: (ctx, val, child) =>
                                        Transform.scale(scale: val, child: child),
                                    child: GestureDetector(
                                      onTap: () {
                                        if (photo.isEmpty) return;
                                        Navigator.push(context,
                                          PageRouteBuilder(
                                            opaque: false,
                                            barrierColor: Colors.black,
                                            pageBuilder: (_, __, ___) =>
                                                _FullScreenPhoto(photo: photo, name: name),
                                            transitionsBuilder: (_, anim, __, child) =>
                                                FadeTransition(opacity: anim, child: child),
                                          ),
                                        );
                                      },
                                      child: Hero(
                                        tag: 'instructor-photo-' + widget.instructorId,
                                        child: Container(
                                          width: 160, height: 160,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: Colors.white, width: 4),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.3),
                                                blurRadius: 16,
                                              ),
                                            ],
                                          ),
                                          child: ClipOval(
                                            child: photo.isNotEmpty
                                                ? Image.network(photo, fit: BoxFit.cover,
                                                    errorBuilder: (_, __, ___) => Container(
                                                      color: Colors.white24,
                                                      child: const Icon(Icons.person,
                                                          color: Colors.white, size: 80)))
                                                : Container(
                                                    color: Colors.white24,
                                                    child: const Icon(Icons.person,
                                                        color: Colors.white, size: 80)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  // Name below photo
                                  Text(name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  if (speciality.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                            color: Colors.white.withOpacity(0.4)),
                                      ),
                                      child: Text(speciality,
                                        style: const TextStyle(
                                            color: Colors.white, fontSize: 13)),
                                    ),
                                  ],

                                  const SizedBox(height: 20),

                                  // Stats row
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14, horizontal: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: Colors.white.withOpacity(0.2)),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                                      children: [
                                        _statItem(
                                          courses.length.toString(),
                                          locale.isKurdish ? 'کۆرس' : locale.isArabic ? 'دورة' : 'Courses',
                                          Icons.school, iconColor: const Color(0xFFFFD700),
                                        ),
                                        Container(width: 1, height: 30, color: Colors.white30),
                                        _statItem(
                                          totalStudents.toString(),
                                          locale.isKurdish ? 'قوتابی' : locale.isArabic ? 'طالب' : 'Students',
                                          Icons.people, iconColor: const Color(0xFFFFD700),
                                        ),
                                        Container(width: 1, height: 30, color: Colors.white30),
                                        _statItem(
                                          (u['rating'] ?? '4.8').toString(),
                                          locale.isKurdish ? 'ڕیتینگ' : locale.isArabic ? 'تقييم' : 'Rating',
                                          Icons.star, iconColor: const Color(0xFFFFD700),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Bio card
                            if (bio.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 10, offset: const Offset(0, 4))],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Container(
                                        width: 4, height: 18,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        locale.isKurdish ? 'دەربارە' : locale.isArabic ? 'نبذة' : 'About',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold, fontSize: 15),
                                      ),
                                    ]),
                                    const SizedBox(height: 10),
                                    Text(bio,
                                      style: TextStyle(
                                          color: Colors.grey.shade700,
                                          fontSize: 14, height: 1.7)),
                                  ],
                                ),
                              ),

                            // Contact card
                            if (phone.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 10, offset: const Offset(0, 4))],
                                ),
                                child: Row(children: [
                                  Container(
                                    width: 40, height: 40,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF000D6B).withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.phone,
                                        color: Color(0xFF000D6B), size: 18),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(phone,
                                    style: const TextStyle(
                                        color: Color(0xFF000D6B), fontWeight: FontWeight.bold,
                                        fontSize: 15)),
                                ]),
                              ),

                            // Courses header
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                              child: Row(children: [
                                Container(width: 4, height: 22,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF000D6B), Color(0xFF0080C2)],
                                    ),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  locale.isKurdish ? 'کۆرسەکان' : locale.isArabic ? 'الدورات' : 'Courses',
                                  style: const TextStyle(
                                      fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFD700),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(courses.length.toString(),
                                      style: const TextStyle(
                                          color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 12)),
                                ),
                              ]),
                            ),

                            // Courses list
                            if (courses.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(40),
                                child: Column(children: [
                                  Icon(Icons.school_outlined,
                                      size: 56, color: Colors.grey.shade300),
                                  const SizedBox(height: 8),
                                  Text(locale.isKurdish ? 'هیچ کۆرسێک نییە'
                                      : locale.isArabic ? 'لا توجد دورات' : 'No courses yet',
                                    style: TextStyle(color: Colors.grey.shade400)),
                                ]),
                              )
                            else
                              ...courses.asMap().entries.map((e) {
                                final idx = e.key;
                                final doc = e.value;
                                final data = doc.data() as Map<String, dynamic>;
                                final title = locale.isKurdish
                                    ? data['title_ku'] ?? data['title_en'] ?? ''
                                    : locale.isArabic
                                        ? data['title_ar'] ?? data['title_en'] ?? ''
                                        : data['title_en'] ?? '';
                                final thumbnail = data['thumbnail'] ?? '';
                                final price = data['price'] ?? 0;
                                final rating = data['rating'] ?? 0.0;
                                final students = data['totalStudents'] ?? 0;
                                final courseColor = data['courseColor'] != null
                                    ? Color(data['courseColor'] as int)
                                    : AppColors.primary;

                                return TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0.0, end: 1.0),
                                  duration: Duration(milliseconds: 300 + idx * 100),
                                  curve: Curves.easeOut,
                                  builder: (ctx, val, child) => Opacity(
                                      opacity: val,
                                      child: Transform.translate(
                                          offset: Offset(0, 20 * (1 - val)),
                                          child: child)),
                                  child: GestureDetector(
                                    onTap: () => context.go('/course/' + doc.id),
                                    child: Container(
                                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [BoxShadow(
                                            color: Colors.black.withOpacity(0.06),
                                            blurRadius: 12, offset: const Offset(0, 4))],
                                      ),
                                      child: Row(children: [
                                        ClipRRect(
                                          borderRadius: const BorderRadius.only(
                                            topLeft: Radius.circular(16),
                                            bottomLeft: Radius.circular(16),
                                          ),
                                          child: Container(
                                            width: 100, height: 100,
                                            color: courseColor,
                                            child: thumbnail.isNotEmpty
                                                ? Image.network(thumbnail, fit: BoxFit.cover,
                                                    errorBuilder: (_, __, ___) =>
                                                        const Icon(Icons.play_circle,
                                                            color: Colors.white, size: 36))
                                                : const Icon(Icons.play_circle,
                                                    color: Colors.white, size: 36),
                                          ),
                                        ),
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(title,
                                                  style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 14),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis),
                                                const SizedBox(height: 6),
                                                Row(children: [
                                                  const Icon(Icons.star,
                                                      color: Color(0xFFFFD700), size: 13),
                                                  Text(' ' + rating.toString(),
                                                      style: const TextStyle(fontSize: 12)),
                                                  const SizedBox(width: 8),
                                                  Icon(Icons.people,
                                                      color: Colors.grey.shade400, size: 13),
                                                  Text(' ' + students.toString(),
                                                      style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.grey.shade500)),
                                                ]),
                                                const SizedBox(height: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                      horizontal: 10, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: price == 0
                                                        ? Colors.green.withOpacity(0.1)
                                                        : const Color(0xFF000D6B).withOpacity(0.08),
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Text(
                                                    price == 0
                                                        ? (locale.isKurdish ? 'بەخۆرایی' : locale.isArabic ? 'مجاني' : 'Free')
                                                        : '\$' + price.toString(),
                                                    style: TextStyle(
                                                      color: price == 0
                                                          ? Colors.green
                                                          : const Color(0xFF000D6B),
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: Icon(Icons.arrow_forward_ios,
                                              color: AppColors.primary, size: 14),
                                        ),
                                      ]),
                                    ),
                                  ),
                                );
                              }).toList(),
                            const SizedBox(height: 32),
                          ],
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
    );
  }

  Widget _statItem(String value, String label, IconData icon, {Color iconColor = Colors.white70}) {
    return Column(
      children: [
        Icon(icon, color: iconColor, size: 18),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                color: Colors.white.withOpacity(0.7), fontSize: 11)),
      ],
    );
  }
}

class _FullScreenPhoto extends StatefulWidget {
  final String photo;
  final String name;
  const _FullScreenPhoto({required this.photo, required this.name});

  @override
  State<_FullScreenPhoto> createState() => _FullScreenPhotoState();
}

class _FullScreenPhotoState extends State<_FullScreenPhoto>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleCtrl;
  late Animation<double> _scaleAnim;
  double _scale = 1.0;
  double _previousScale = 1.0;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _scaleAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(parent: _scaleCtrl, curve: Curves.easeOut));
    _scaleCtrl.forward();
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => context.go('/home'),
        onScaleStart: (details) => _previousScale = _scale,
        onScaleUpdate: (details) {
          setState(() {
            _scale = (_previousScale * details.scale).clamp(0.5, 4.0);
          });
        },
        onScaleEnd: (_) {
          if (_scale < 1.0) {
            setState(() => _scale = 1.0);
          }
        },
        child: Stack(
          children: [
            // Dark background
            Container(color: Colors.black),
            // Full screen image
            Center(
              child: ScaleTransition(
                scale: _scaleAnim,
                child: Transform.scale(
                  scale: _scale,
                  child: Hero(
                    tag: 'instructor-photo-' + widget.name,
                    child: InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 4.0,
                      child: Image.network(
                        widget.photo,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.person, color: Colors.white, size: 100),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Close button
            Positioned(
              top: 50, right: 16,
              child: GestureDetector(
                onTap: () => context.go('/home'),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 24),
                ),
              ),
            ),
            // Name at bottom
            Positioned(
              bottom: 40, left: 0, right: 0,
              child: Text(
                widget.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
