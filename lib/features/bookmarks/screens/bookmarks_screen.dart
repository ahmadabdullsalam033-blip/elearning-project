import '../../../core/utils/number_utils.dart';
import '../../../core/utils/number_utils.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
            final from = GoRouterState.of(context).extra as String?;
            context.go(from == 'home' ? '/home' : '/profile');
          },
        ),
        title: Text(locale.tr('bookmarks')),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: () => _clearAll(context, user),
            tooltip: 'هەموو بسڕەرەوە',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookmarks')
            .doc(user?.uid)
            .collection('courses')
            .orderBy('savedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bookmark_border,
                      size: 100, color: Colors.grey.shade200),
                  const SizedBox(height: 20),
                  Text(locale.tr('no_bookmarks'),
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    'کۆرسەکان ببینە و بیان پاربگرە',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.explore),
                    label: Text(locale.tr('browse_courses')),
                    onPressed: () => context.go('/home'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final courseId = doc.id;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('courses')
                    .doc(courseId)
                    .get(),
                builder: (context, courseSnapshot) {
                  if (!courseSnapshot.hasData) {
                    return const SizedBox();
                  }

                  final courseData = courseSnapshot.data?.data()
                      as Map<String, dynamic>? ?? {};
                  final title = locale.isKurdish
                      ? courseData['title_ku'] ??
                          courseData['title_en'] ?? ''
                      : locale.isArabic
                          ? courseData['title_ar'] ??
                              courseData['title_en'] ?? ''
                          : courseData['title_en'] ?? '';
                  final price = courseData['price'] ?? 0;
                  final rating = courseData['rating'] ?? 0.0;
                  final students =
                      courseData['totalStudents'] ?? 0;
                  final category = courseData['category'] ?? '';

                  return Dismissible(
                    key: Key(courseId),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => _removeBookmark(
                        context, user?.uid, courseId),
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete,
                              color: Colors.white, size: 28),
                          Text('سڕینەوە',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12)),
                        ],
                      ),
                    ),
                    child: GestureDetector(
                      onTap: () =>
                          context.go('/course/$courseId'),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  Colors.black.withOpacity(0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            // Course thumbnail
                            Stack(
                              children: [
                                Container(
                                  height: 140,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColors.primary,
                                        AppColors.primaryDark,
                                      ],
                                    ),
                                    borderRadius:
                                        const BorderRadius.vertical(
                                            top: Radius.circular(
                                                20)),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                        Icons.play_circle_outline,
                                        color: Colors.white,
                                        size: 56),
                                  ),
                                ),
                                // Bookmark icon
                                Positioned(
                                  top: 12,
                                  right: 12,
                                  child: GestureDetector(
                                    onTap: () => _removeBookmark(
                                        context,
                                        user?.uid,
                                        courseId),
                                    child: Container(
                                      padding:
                                          const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withOpacity(0.1),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                          Icons.bookmark,
                                          color: AppColors.primary,
                                          size: 20),
                                    ),
                                  ),
                                ),
                                // Category badge
                                Positioned(
                                  top: 12,
                                  left: 12,
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white
                                          .withOpacity(0.9),
                                      borderRadius:
                                          BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      category,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Course info
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Icon(Icons.star,
                                          color: Colors.amber,
                                          size: 16),
                                      Text(' $rating  ',
                                          style: const TextStyle(
                                              fontSize: 13)),
                                      Icon(Icons.people_outline,
                                          size: 16,
                                          color:
                                              Colors.grey.shade500),
                                      Text(' $students',
                                          style: TextStyle(
                                              fontSize: 13,
                                              color: Colors
                                                  .grey.shade500)),
                                      const Spacer(),
                                      Container(
                                        padding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 6),
                                        decoration: BoxDecoration(
                                          color: price == 0
                                              ? AppColors.success
                                                  .withOpacity(0.1)
                                              : AppColors.primary
                                                  .withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(
                                                  20),
                                        ),
                                        child: Text(
                                          price == 0
                                              ? locale.tr('free')
                                              : locale.isKurdish ? '${toArabicNumerals((price as num).toInt())} دیناری عێراقی' : locale.isArabic ? '${toArabicNumerals((price as num).toInt())} دینار العراقي' : '${(price as num).toInt()} IQD',
                                          style: TextStyle(
                                            color: price == 0
                                                ? AppColors.success
                                                : AppColors.primary,
                                            fontWeight:
                                                FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      icon: const Icon(
                                          Icons.play_arrow,
                                          size: 18),
                                      label:
                                          Text(locale.tr('start_learning')),
                                      onPressed: () => context
                                          .go('/course/$courseId'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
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

  Future<void> _removeBookmark(
      BuildContext context, String? userId, String courseId) async {
    if (userId == null) return;
    await FirebaseFirestore.instance
        .collection('bookmarks')
        .doc(userId)
        .collection('courses')
        .doc(courseId)
        .delete();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لە پاراستووەکان سڕایەوە'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _clearAll(
      BuildContext context, User? user) async {
    if (user == null) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('هەموو بسڕەرەوە؟'),
        content:
            const Text('دڵنیایت لە سڕینەوەی هەموو پاراستووەکان؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('نەخێر'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.pop(context);
              final bookmarks = await FirebaseFirestore.instance
                  .collection('bookmarks')
                  .doc(user.uid)
                  .collection('courses')
                  .get();
              for (final doc in bookmarks.docs) {
                await doc.reference.delete();
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('هەموو پاراستووەکان سڕایەوە')),
                );
              }
            },
            child: const Text('بەڵێ، بسڕەرەوە'),
          ),
        ],
      ),
    );
  }
}
