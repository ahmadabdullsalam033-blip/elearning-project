import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class ReviewsScreen extends StatefulWidget {
  final String courseId;
  const ReviewsScreen({super.key, required this.courseId});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  double _myRating = 0;
  final _reviewController = TextEditingController();
  bool _isLoading = false;
  bool _hasReviewed = false;

  @override
  void initState() {
    super.initState();
    _checkExistingReview();
  }

  Future<void> _checkExistingReview() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('courses')
        .doc(widget.courseId)
        .collection('reviews')
        .doc(user.uid)
        .get();
    if (doc.exists && mounted) {
      setState(() {
        _hasReviewed = true;
        _myRating = (doc.data()?['rating'] ?? 0).toDouble();
        _reviewController.text = doc.data()?['review'] ?? '';
      });
    }
  }

  Future<void> _submitReview() async {
    if (_myRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a rating')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Save review
      await FirebaseFirestore.instance
          .collection('courses')
          .doc(widget.courseId)
          .collection('reviews')
          .doc(user.uid)
          .set({
        'userId': user.uid,
        'userEmail': user.email,
        'rating': _myRating,
        'review': _reviewController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Update course average rating
      final reviews = await FirebaseFirestore.instance
          .collection('courses')
          .doc(widget.courseId)
          .collection('reviews')
          .get();

      double totalRating = 0;
      for (final doc in reviews.docs) {
        totalRating += (doc.data()['rating'] ?? 0).toDouble();
      }
      final avgRating = totalRating / reviews.docs.length;

      await FirebaseFirestore.instance
          .collection('courses')
          .doc(widget.courseId)
          .update({
        'rating': double.parse(avgRating.toStringAsFixed(1)),
        'totalReviews': reviews.docs.length,
      });

      setState(() => _hasReviewed = true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review submitted! ⭐'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(locale.tr('reviews'))),
      body: Column(
        children: [
          // Write review section
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.primary.withOpacity(0.05),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _hasReviewed ? 'Your Review' : 'Write a Review',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // Star rating
                Row(
                  children: List.generate(5, (index) {
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _myRating = index + 1.0),
                      child: Icon(
                        index < _myRating
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                        size: 36,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _reviewController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Share your experience...',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: _isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    label: Text(_hasReviewed
                        ? 'Update Review'
                        : 'نێردنی بۆچوون'),
                    onPressed: _isLoading ? null : _submitReview,
                  ),
                ),
              ],
            ),
          ),

          // All reviews list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('courses')
                  .doc(widget.courseId)
                  .collection('reviews')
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
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.rate_review_outlined,
                            size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text('No reviews yet'),
                        const SizedBox(height: 8),
                        const Text('Be the first to review!',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final data = snapshot.data!.docs[index].data()
                        as Map<String, dynamic>;
                    final rating =
                        (data['rating'] ?? 0).toDouble();
                    final email = data['userEmail'] ?? '';
                    final review = data['review'] ?? '';
                    final isMe = data['userId'] ==
                        FirebaseAuth.instance.currentUser?.uid;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor:
                                      AppColors.primary,
                                  radius: 20,
                                  child: Text(
                                    email.isNotEmpty
                                        ? email
                                            .substring(0, 1)
                                            .toUpperCase()
                                        : 'U',
                                    style: const TextStyle(
                                        color: Colors.white),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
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
                                                    FontWeight.bold),
                                          ),
                                          if (isMe) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration:
                                                  BoxDecoration(
                                                color: AppColors
                                                    .primary
                                                    .withOpacity(0.1),
                                                borderRadius:
                                                    BorderRadius
                                                        .circular(4),
                                              ),
                                              child: const Text(
                                                  'You',
                                                  style: TextStyle(
                                                      color: AppColors
                                                          .primary,
                                                      fontSize: 10)),
                                            ),
                                          ],
                                        ],
                                      ),
                                      Row(
                                        children: List.generate(
                                            5,
                                            (i) => Icon(
                                                  i < rating
                                                      ? Icons.star
                                                      : Icons
                                                          .star_border,
                                                  color: Colors.amber,
                                                  size: 16,
                                                )),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (review.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(review,
                                  style: const TextStyle(
                                      fontSize: 14, height: 1.5)),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
