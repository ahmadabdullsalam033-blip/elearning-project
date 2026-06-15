import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/video_player_widget.dart';
import '../../quiz/screens/quiz_screen.dart';
import '../../comments/widgets/comments_widget.dart';

class LessonScreen extends StatefulWidget {
  final String lessonId;
  const LessonScreen({super.key, required this.lessonId});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> with WidgetsBindingObserver {
  bool _isCompleted = false;
  int _selectedTab = 0;
  Map<String, dynamic>? _lessonData;
  bool _isLoading = true;
  String _courseId = '';
  String _lessonDocId = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLesson();
  }

  void _showRecordingWarning() {
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.security, color: Colors.red),
              SizedBox(width: 8),
              Text('⚠️ ئاگادارکردنەوە'),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'تۆمارکردن، کۆپیکردن یان بڵاوکردنەوەی ئەم ڤیدیۆیە قەدەغەیە!',
                style: TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                'Recording, copying or sharing this video is strictly prohibited!',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                'التسجيل أو النسخ أو المشاركة ممنوع منعاً باتاً!',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.fingerprint, color: Colors.red, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'ناسنامەکەت تۆمار دەکرێت',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('تێگەیشتم - I Understand'),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _loadLesson() async {
    try {
      final parts = widget.lessonId.split('-lesson-');
      _courseId = parts.isNotEmpty ? parts[0] : '';
      final lessonIndex =
          parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;

      final lessonsSnapshot = await FirebaseFirestore.instance
          .collection('courses')
          .doc(_courseId)
          .collection('lessons')
          .orderBy('order')
          .get();

      if (lessonsSnapshot.docs.isNotEmpty) {
        final index =
            lessonIndex < lessonsSnapshot.docs.length
                ? lessonIndex
                : 0;
        final doc = lessonsSnapshot.docs[index];
        _lessonDocId = doc.id;
        final data = doc.data();
        setState(() {
          _lessonData = data;
          _isLoading = false;
        });
        _showRecordingWarning();
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markComplete() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('enrollments')
        .doc(user.uid)
        .collection('courses')
        .doc(_courseId)
        .set({
      'completedLessons':
          FieldValue.arrayUnion([_lessonDocId]),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    setState(() => _isCompleted = true);

    // Check if all lessons completed
    if (mounted) {
      final enrollment = await FirebaseFirestore.instance
          .collection('enrollments')
          .doc(user.uid)
          .collection('courses')
          .doc(_courseId)
          .get();

      final completedLessons = List.from(
          enrollment.data()?['completedLessons'] ?? []);

      final allLessons = await FirebaseFirestore.instance
          .collection('courses')
          .doc(_courseId)
          .collection('lessons')
          .get();

      final allCompleted =
          completedLessons.length >= allLessons.docs.length;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(allCompleted
                ? '🎉 پیرۆزبێت! هەموو وانەکانت تەواوکرد!'
                : '✅ وانە تەواوکرا!'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 3),
          ),
        );

        // Show certificate dialog if all completed
        if (allCompleted) {
          await Future.delayed(const Duration(seconds: 1));
          if (mounted) {
            _showCertificateDialog();
          }
        }
      }
    }
  }

  void _showCertificateDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.workspace_premium,
                color: Colors.amber, size: 64),
            const SizedBox(height: 16),
            const Text(
              '🎓 پیرۆزبێت!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'هەموو وانەکانی ئەم کۆرسەت تەواوکرد! ئێستا دەتوانیت بەڵگەنامەکەت وەربگریت',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.download),
              label: const Text('وەرگرتنی بەڵگەنامە'),
              onPressed: () {
                Navigator.pop(context);
                context.go('/certificate/\$_courseId');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 14),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('دواتر'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (mounted) {
        // Navigate away immediately - no resume possible
        Navigator.of(context).popUntil((route) => route.isFirst);
        context.go('/home');
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    String title = '';
    if (_lessonData != null) {
      final ku = (_lessonData!['title_ku'] ?? '').toString();
      final en = (_lessonData!['title_en'] ?? '').toString();
      final ar = (_lessonData!['title_ar'] ?? '').toString();
      if (locale.isKurdish) title = ku.isNotEmpty ? ku : (en.isNotEmpty ? en : ar);
      else if (locale.isArabic) title = ar.isNotEmpty ? ar : (en.isNotEmpty ? en : ku);
      else title = en.isNotEmpty ? en : (ku.isNotEmpty ? ku : ar);
    }

    final videoUrl = _lessonData?['videoUrl'] ?? '';
    final duration = _lessonData?['duration'] ?? 0;
    final parts = widget.lessonId.split('-lesson-');
    final lessonIndex =
        parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title,
            style: const TextStyle(fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/course/$_courseId'),
        ),
      ),
      body: Column(
        children: [
          // Video Player - Always LTR regardless of language
          Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: double.infinity,
              height: 220,
              child: VideoPlayerWidget(
                videoUrl: videoUrl,
                isNetwork: videoUrl.isNotEmpty,
              ),
            ),
          ),
                    // Tabs
          Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Row(
              children: [
                _buildTab(locale.tr('overview'), 0),
                _buildTab(locale.tr('notes'), 1),
                _buildTab(locale.tr('quiz'), 2),
                _buildTab(locale.tr('comments'), 3),
              ],
            ),
          ),

          const Divider(height: 1),

          // Content
          Expanded(
            child: _buildTabContent(
                locale, duration, lessonIndex),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String title, int index) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected
                    ? AppColors.primary
                    : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected
                  ? AppColors.primary
                  : Colors.grey,
              fontWeight: isSelected
                  ? FontWeight.bold
                  : FontWeight.normal,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(
      LocaleProvider locale, int duration, int lessonIndex) {
    switch (_selectedTab) {
      case 0:
        return _buildOverview(locale, duration, lessonIndex);
      case 1:
        return _buildNotes(locale);
      case 2:
        return _buildQuiz();
      case 3:
        return SingleChildScrollView(
          child: CommentsWidget(
            courseId: _courseId,
            lessonId: _lessonDocId,
          ),
        );
      default:
        return const SizedBox();
    }
  }

  Widget _buildOverview(
      LocaleProvider locale, int duration, int lessonIndex) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _lessonData?['title_en'] ?? '',
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.access_time,
                  size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Text(locale.isKurdish ? '$duration کاتژمێر' : locale.isArabic ? '$duration دقيقة' : '$duration minutes',
                  style:
                      const TextStyle(color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 24),

          if (!_isCompleted)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check_circle),
                label: Text(locale.tr('mark_complete')),
                onPressed: _markComplete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  padding:
                      const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.success),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle,
                      color: AppColors.success),
                  SizedBox(width: 8),
                  Text('Lesson Completed! 🎉',
                      style: TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.arrow_back,
                      size: 16),
                  label: Text(
                      locale.tr('previous_lesson'),
                      style:
                          const TextStyle(fontSize: 12)),
                  onPressed: lessonIndex > 0
                      ? () => context.go(
                          '/lesson/$_courseId-lesson-${lessonIndex - 1}')
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.arrow_forward,
                      size: 16),
                  label: Text(locale.tr('next_lesson'),
                      style:
                          const TextStyle(fontSize: 12)),
                  onPressed: () => context.go(
                      '/lesson/$_courseId-lesson-${lessonIndex + 1}'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotes(LocaleProvider locale) {
    final notesController = TextEditingController();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(locale.isKurdish ? 'تێبینییەکانم' : locale.isArabic ? 'ملاحظاتي' : 'My Notes',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Expanded(
            child: TextField(
              controller: notesController,
              maxLines: null,
              expands: true,
              decoration: InputDecoration(
                hintText: locale.isKurdish ? 'تێبینییەکانت لێرە بنووسە...' : locale.isArabic ? 'اكتب ملاحظاتك هنا...' : 'Write your notes here...',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: Text(locale.isKurdish ? 'پاشەکەوتکردن' : locale.isArabic ? 'حفظ الملاحظات' : 'Save Notes'),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Notes saved!')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuiz() {
    if (_lessonDocId.isEmpty || _courseId.isEmpty) {
      return const Center(
        child: Text('تاقیکردنەوە بارناکرێت'),
      );
    }
    return QuizScreen(
      courseId: _courseId,
      lessonId: _lessonDocId,
    );
  }
}
