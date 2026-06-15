import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class CertificateScreen extends StatelessWidget {
  final String courseId;
  const CertificateScreen({super.key, required this.courseId});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(locale.tr('certificate')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/profile'),
        ),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('courses')
            .doc(courseId)
            .get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data =
              snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final title = locale.isKurdish ? (data['title_ku'] ?? data['title_en'] ?? '') : locale.isArabic ? (data['title_ar'] ?? data['title_en'] ?? '') : (data['title_en'] ?? data['title_ku'] ?? '');

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 20),

                // Certificate Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.primary, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Top decoration
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 50,
                            height: 6,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const Icon(Icons.workspace_premium,
                              color: AppColors.primary, size: 40),
                          Container(
                            width: 50,
                            height: 6,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Shkar Logo
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Center(
                          child: Text('S',
                              style: TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      const Text('SHKAR',
                          style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              letterSpacing: 4)),

                      const SizedBox(height: 8),
                      const Text('Certificate of Completion',
                          style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                              letterSpacing: 2)),

                      const SizedBox(height: 32),
                      const Text('This is to certify that',
                          style: TextStyle(color: Colors.grey)),

                      const SizedBox(height: 12),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 12),
                      const Text(
                          'has successfully completed the course',
                          style: TextStyle(color: Colors.grey)),

                      const SizedBox(height: 16),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 32),
                      Container(
                        height: 1,
                        color: Colors.grey.shade200,
                      ),
                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            children: [
                              Text(
                                DateTime.now()
                                    .toString()
                                    .substring(0, 10),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              const Text('Date',
                                  style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12)),
                            ],
                          ),
                          Column(
                            children: [
                              const Text('Shkar Academy',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold)),
                              const Text('Issued by',
                                  style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12)),
                            ],
                          ),
                        ],
                      ),

                      // Bottom decoration
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 80,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.secondary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          Container(
                            width: 80,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Save button
                ElevatedButton.icon(
                  icon: const Icon(Icons.download),
                  label: const Text('Save Certificate'),
                  onPressed: () async {
                    await FirebaseFirestore.instance
                        .collection('certificates')
                        .add({
                      'userId': user?.uid,
                      'courseId': courseId,
                      'courseTitle': title,
                      'issuedAt': FieldValue.serverTimestamp(),
                    });
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Certificate saved! 🎉'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.share),
                  label: const Text('Share Certificate'),
                  onPressed: () {},
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
