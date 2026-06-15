import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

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
        title: Text(locale.tr('chat')),
      ),
      body: FutureBuilder<QuerySnapshot>(
        future: FirebaseFirestore.instance
            .collection('enrollments')
            .doc(user?.uid)
            .collection('courses')
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator());
          }

          if (!snapshot.hasData ||
              snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_outlined,
                      size: 80, color: Colors.grey.shade200),
                  const SizedBox(height: 16),
                  const Text(
                    'هیچ چاتێک نییە\nپێشت کۆرسێک تۆمار بکە',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.explore),
                    label: Text(locale.tr('browse_courses')),
                    onPressed: () => context.go('/profile'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final courseId = snapshot.data!.docs[index].id;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('courses')
                    .doc(courseId)
                    .get(),
                builder: (context, courseSnapshot) {
                  if (!courseSnapshot.hasData) {
                    return const SizedBox();
                  }

                  final courseData =
                      courseSnapshot.data?.data()
                          as Map<String, dynamic>? ?? {};
                  final title = locale.isKurdish
                      ? courseData['title_ku'] ??
                          courseData['title_en'] ?? ''
                      : locale.isArabic
                          ? courseData['title_ar'] ??
                              courseData['title_en'] ?? ''
                          : courseData['title_en'] ?? '';

                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('chats')
                        .doc(courseId)
                        .collection('messages')
                        .orderBy('createdAt',
                            descending: true)
                        .limit(1)
                        .snapshots(),
                    builder: (context, msgSnapshot) {
                      final lastMsg = msgSnapshot
                              .data?.docs.isNotEmpty ==
                          true
                          ? (msgSnapshot.data!.docs.first
                                  .data()
                              as Map<String, dynamic>)[
                              'message']
                          : 'پەیامێک بنێرە...';

                      final msgCount = msgSnapshot
                              .data?.docs.length ??
                          0;

                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              courseId: courseId,
                              courseName: title,
                            ),
                          ),
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(
                              bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withOpacity(0.06),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              // Course icon
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient:
                                      const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.primaryDark,
                                    ],
                                  ),
                                  borderRadius:
                                      BorderRadius.circular(
                                          16),
                                ),
                                child: const Icon(
                                    Icons.play_circle,
                                    color: Colors.white,
                                    size: 28),
                              ),
                              const SizedBox(width: 14),

                              // Course info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontWeight:
                                            FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow
                                          .ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      lastMsg,
                                      style: TextStyle(
                                        color: Colors
                                            .grey.shade500,
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow
                                          .ellipsis,
                                    ),
                                  ],
                                ),
                              ),

                              // Message count badge
                              if (msgCount > 0)
                                Container(
                                  padding:
                                      const EdgeInsets.all(8),
                                  decoration:
                                      const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '$msgCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
                                ),

                              const SizedBox(width: 8),
                              Icon(Icons.arrow_forward_ios,
                                  size: 14,
                                  color: Colors.grey.shade400),
                            ],
                          ),
                        ),
                      );
                    },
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
