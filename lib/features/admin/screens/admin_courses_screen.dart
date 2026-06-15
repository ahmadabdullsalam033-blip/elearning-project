import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../instructor/screens/manage_course_screen.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';

class AdminCoursesScreen extends StatelessWidget {
  const AdminCoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(locale.tr('manage_courses'))),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('courses')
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
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final isFeatured = data['isFeatured'] ?? false;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.play_circle,
                        color: AppColors.primary),
                  ),
                  title: Text(data['title_en'] ?? ''),
                  subtitle: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                          '${data['totalStudents'] ?? 0} students · ${data['price'] == 0 ? 'بەخۆرایی' : '${data['price']} IQD'}'),
                      Row(
                        children: [
                          const Icon(Icons.star,
                              color: Colors.amber, size: 14),
                          Text(' ${data['rating'] ?? 0}'),
                          if (isFeatured) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber
                                    .withOpacity(0.1),
                                borderRadius:
                                    BorderRadius.circular(4),
                              ),
                              child: Text(locale.tr('featured'),
                                  style: TextStyle(
                                      color: Colors.amber,
                                      fontSize: 10)),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      switch (value) {
                        case 'edit':
                          Navigator.push(context,
                            MaterialPageRoute(
                              builder: (_) => ManageCourseScreen(
                                courseId: doc.id,
                              ),
                            ),
                          );
                          break;
                        case 'feature':
                          await doc.reference.update(
                              {'isFeatured': !isFeatured});
                          break;
                        case 'delete':
                          await doc.reference.delete();
                          break;
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(
                          const SnackBar(
                              content: Text('Updated!')),
                        );
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(children: [
                          const Icon(Icons.edit, color: Colors.blue),
                          const SizedBox(width: 8),
                          const Text('دەستکاریکردن'),
                        ]),
                      ),
                      PopupMenuItem(
                        value: 'feature',
                        child: Row(children: [
                          Icon(
                            isFeatured
                                ? Icons.star_border
                                : Icons.star,
                            color: Colors.amber,
                          ),
                          const SizedBox(width: 8),
                          Text(isFeatured
                              ? 'Unfeature'
                              : 'Feature'),
                        ]),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(children: [
                          Icon(Icons.delete,
                              color: AppColors.error),
                          SizedBox(width: 8),
                          Text('Delete Course'),
                        ]),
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
}
