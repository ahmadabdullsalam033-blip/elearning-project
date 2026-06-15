import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';

class CommentsWidget extends StatefulWidget {
  final String courseId;
  final String lessonId;

  const CommentsWidget({
    super.key,
    required this.courseId,
    required this.lessonId,
  });

  @override
  State<CommentsWidget> createState() => _CommentsWidgetState();
}

class _CommentsWidgetState extends State<CommentsWidget> {
  final _commentController = TextEditingController();
  bool _isLoading = false;

  Future<void> _submitComment() async {
    if (_commentController.text.trim().isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('courses')
          .doc(widget.courseId)
          .collection('lessons')
          .doc(widget.lessonId)
          .collection('comments')
          .add({
        'userId': user.uid,
        'userEmail': user.email,
        'comment': _commentController.text.trim(),
        'likes': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _commentController.clear();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(locale.isKurdish ? 'کۆمێنتەکان' : locale.isArabic ? 'التعليقات' : 'Comments',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold)),
        ),

        // Comment input
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary,
                child: Text(
                  user?.email?.substring(0, 1).toUpperCase() ??
                      'U',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: InputDecoration(
                    hintText: locale.isKurdish ? 'پرسیار بکە یان کۆمێنت بێزارە...' : locale.isArabic ? 'اطرح سؤالاً أو اترك تعليقاً...' : 'Ask a question or leave a comment...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    suffixIcon: IconButton(
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2),
                            )
                          : const Icon(Icons.send,
                              color: AppColors.primary),
                      onPressed: _isLoading
                          ? null
                          : _submitComment,
                    ),
                  ),
                  onSubmitted: (_) => _submitComment(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Comments list
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('courses')
              .doc(widget.courseId)
              .collection('lessons')
              .doc(widget.lessonId)
              .collection('comments')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator());
            }
            if (!snapshot.hasData ||
                snapshot.data!.docs.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: Text(locale.isKurdish ? 'هیچ کۆمێنتێک نییە. یەکەمین بە!' : locale.isArabic ? 'لا تعليقات بعد. كن الأول!' : 'No comments yet. Be the first!',
                      style: TextStyle(color: Colors.grey)),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                final doc = snapshot.data!.docs[index];
                final data = doc.data() as Map<String, dynamic>;
                final isMe = data['userId'] == user?.uid;
                final email = data['userEmail'] ?? '';
                final comment = data['comment'] ?? '';
                final likes = data['likes'] ?? 0;
                final createdAt = data['createdAt'];

                return Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  child: Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: isMe
                            ? AppColors.primary
                            : Colors.grey.shade400,
                        child: Text(
                          email.isNotEmpty
                              ? email
                                  .substring(0, 1)
                                  .toUpperCase()
                              : 'U',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? AppColors.primary
                                        .withOpacity(0.1)
                                    : Colors.grey.shade100,
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        email.split('@')[0],
                                        style: const TextStyle(
                                            fontWeight:
                                                FontWeight.bold,
                                            fontSize: 13),
                                      ),
                                      if (isMe) ...[
                                        const SizedBox(
                                            width: 6),
                                        Container(
                                          padding:
                                              const EdgeInsets
                                                  .symmetric(
                                                  horizontal: 6,
                                                  vertical: 2),
                                          decoration:
                                              BoxDecoration(
                                            color: AppColors
                                                .primary,
                                            borderRadius:
                                                BorderRadius
                                                    .circular(4),
                                          ),
                                          child: const Text(
                                              'You',
                                              style: TextStyle(
                                                  color: Colors
                                                      .white,
                                                  fontSize: 9)),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(comment,
                                      style: const TextStyle(
                                          fontSize: 14,
                                          height: 1.4)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  createdAt != null
                                      ? _timeAgo(
                                          (createdAt as dynamic)
                                              .toDate())
                                      : '',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey),
                                ),
                                const SizedBox(width: 16),
                                GestureDetector(
                                  onTap: () async {
                                    await doc.reference.update({
                                      'likes':
                                          FieldValue.increment(1),
                                    });
                                  },
                                  child: Row(
                                    children: [
                                      const Icon(
                                          Icons.thumb_up_outlined,
                                          size: 14,
                                          color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Text('$likes',
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                if (isMe) ...[
                                  const SizedBox(width: 16),
                                  GestureDetector(
                                    onTap: () async {
                                      await doc.reference
                                          .delete();
                                    },
                                    child: Text(locale.tr('delete'),
                                        style: TextStyle(
                                            fontSize: 11,
                                            color:
                                                AppColors.error)),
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
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }
}
