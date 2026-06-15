import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class MyLearningScreen extends StatelessWidget {
  final String from;
  const MyLearningScreen({super.key, this.from = 'home'});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go(from == 'profile' ? '/profile' : '/home'),
        ),title: Text(locale.tr('my_learning'))),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('enrollments')
            .doc(user?.uid)
            .collection('courses')
            .snapshots(),
        builder: (context, enrollSnapshot) {
          if (enrollSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!enrollSnapshot.hasData ||
              enrollSnapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.book_outlined,
                      size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(locale.tr('no_courses'),
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Enroll in a course to start learning',
                      style: TextStyle(color: Colors.grey.shade600)),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.explore),
                    label: const Text('Explore Courses'),
                    onPressed: () => context.go(from == 'profile' ? '/profile' : '/home'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: enrollSnapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final enrollData = enrollSnapshot.data!.docs[index].data()
                  as Map<String, dynamic>;
              final courseId = enrollSnapshot.data!.docs[index].id;
              final completedLessons =
                  (enrollData['completedLessons'] as List?)?.length ?? 0;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('courses')
                    .doc(courseId)
                    .get(),
                builder: (context, courseSnapshot) {
                  if (!courseSnapshot.hasData) return const SizedBox();

                  final courseData = courseSnapshot.data?.data()
                      as Map<String, dynamic>? ?? {};
                  final title = locale.isArabic
                      ? courseData['title_ar'] ?? courseData['title_en']
                      : courseData['title_en'] ?? '';
                  final totalLessons =
                      (courseData['totalLessons'] as num?)?.toInt() ?? 1;
                  final progress = totalLessons > 0
                      ? completedLessons / totalLessons
                      : 0.0;
                  final percent = (progress * 100).toInt();
                  final isCompleted = percent >= 100;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Course thumbnail
                        Container(
                          height: 100,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary,
                                AppColors.primaryDark
                              ],
                            ),
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(12)),
                          ),
                          child: Stack(
                            children: [
                              const Center(
                                child: Icon(Icons.play_circle_outline,
                                    color: Colors.white, size: 48),
                              ),
                              if (isCompleted)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.success,
                                      borderRadius:
                                          BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.check_circle,
                                            color: Colors.white,
                                            size: 14),
                                        const SizedBox(width: 4),
                                        Text(locale.tr('completed'),
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '$completedLessons/$totalLessons ${locale.tr('وانە')}',
                                    style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12),
                                  ),
                                  Text(
                                    '$percent%',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress.toDouble(),
                                  backgroundColor: Colors.grey.shade200,
                                  valueColor:
                                      const AlwaysStoppedAnimation(
                                          AppColors.primary),
                                  minHeight: 8,
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Buttons
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.play_arrow,
                                          size: 18),
                                      label: Text(
                                        isCompleted
                                            ? 'Review'
                                            : percent == 0
                                                ? locale.tr(
                                                    'start_learning')
                                                : locale.tr(
                                                    'continue_learning'),
                                        style: const TextStyle(
                                            fontSize: 12),
                                      ),
                                      onPressed: () => context.go(
                                          '/lesson/$courseId-lesson-0'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: isCompleted
                                            ? AppColors.success
                                            : AppColors.primary,
                                        padding:
                                            const EdgeInsets.symmetric(
                                                vertical: 10),
                                      ),
                                    ),
                                  ),
                                  if (isCompleted) ...[
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        icon: const Icon(
                                            Icons.workspace_premium,
                                            size: 18,
                                            color: AppColors.primary),
                                        label: const Text(
                                          'بەڵگەنامە',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.primary),
                                        ),
                                        onPressed: () => context
                                            .go('/certificate/$courseId'),
                                        style: OutlinedButton.styleFrom(
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  vertical: 10),
                                          side: const BorderSide(
                                              color: AppColors.primary),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
