import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import 'add_course_screen.dart';
import 'manage_course_screen.dart';

class InstructorDashboard extends StatelessWidget {
  const InstructorDashboard({super.key});

  void _sendNotificationToAll(BuildContext context) {
    final titleController = TextEditingController();
    final bodyController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('ناردنی ئاگادارکردنەوە'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'سەردێڕ',
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bodyController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Message',
                prefixIcon: Icon(Icons.message),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('هەڵوەشاندنەوە'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.send),
            label: const Text('ناردن'),
            onPressed: () async {
              if (titleController.text.isEmpty ||
                  bodyController.text.isEmpty) {
                return;
              }

              // Send to all users
              final users = await FirebaseFirestore.instance
                  .collection('users')
                  .get();

              for (final user in users.docs) {
                await FirebaseFirestore.instance
                    .collection('notifications')
                    .add({
                  'userId': user.id,
                  'title': titleController.text.trim(),
                  'body': bodyController.text.trim(),
                  'type': 'general',
                  'isRead': false,
                  'createdAt': FieldValue.serverTimestamp(),
                });
              }

              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification sent to all users! 🎉'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/profile'),
        ),
        title: Text(locale.tr('instructor_panel')),
        actions: [
          IconButton(
            icon: const Icon(Icons.manage_accounts),
            tooltip: 'پرۆفایلی مامۆستا',
            onPressed: () => context.go('/instructor-profile'),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_active),
            tooltip: 'ناردنی ئاگادارکردنەوە',
            onPressed: () => _sendNotificationToAll(context),
          ),
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () => context.go('/home'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(locale.tr('add_course')),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddCourseScreen()),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats Row
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('courses')
                  .where('instructor', isEqualTo: user?.email)
                  .snapshots(),
              builder: (context, snapshot) {
                final count = snapshot.data?.docs.length ?? 0;
                return Row(
                  children: [
                    _statCard('کۆرسەکانم', '$count',
                        Icons.book, AppColors.primary),
                    const SizedBox(width: 12),
                    _statCard(locale.isKurdish ? 'قوتابیەکان' : locale.isArabic ? 'الطلاب' : 'Students', '0',
                        Icons.people, AppColors.secondary),
                    const SizedBox(width: 12),
                    _statCard(locale.isKurdish ? 'داهات' : locale.isArabic ? 'الإيرادات' : 'Revenue', '\$0',
                        Icons.attach_money, AppColors.success),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Quick Actions
            Text(locale.tr('quick_actions'),
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _actionCard(
                    context,
                    icon: Icons.notifications_active,
                    title: locale.isKurdish ? 'ئاگادارکردنی قوتابیان' : locale.isArabic ? 'إشعار الطلاب' : 'Notify Students',
                    color: AppColors.secondary,
                    onTap: () => _sendNotificationToAll(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _actionCard(
                    context,
                    icon: Icons.add_circle,
                    title: locale.isKurdish ? 'کۆرسی نوێ' : locale.isArabic ? 'دورة جديدة' : 'New Course',
                    color: AppColors.primary,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AddCourseScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // My Courses
            Text(locale.tr('my_courses'),
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('courses')
                  .where('instructorId', isEqualTo: user?.uid)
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
                      children: [
                        const SizedBox(height: 40),
                        Icon(Icons.book_outlined,
                            size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(locale.tr('no_courses')),
                        const SizedBox(height: 8),
                        const Text(
                          'Click + to create your first course',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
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
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.play_circle,
                              color: AppColors.primary),
                        ),
                        title: Text(locale.isKurdish ? data['title_ku'] ?? data['title_en'] ?? '' : locale.isArabic ? data['title_ar'] ?? data['title_en'] ?? '' : locale.isKurdish ? data['title_ku'] ?? data['title_en'] ?? '' : data['title_en'] ?? ''),
                        subtitle: Text(
                          '${data['totalLessons'] ?? 0} ${locale.isKurdish ? "وانە" : locale.isArabic ? "درس" : "lessons"} · '
                          '${data['price'] == 0 ? 'بەخۆرایی' : locale.isKurdish ? '${data['price']} دیناری عێراقی' : locale.isArabic ? '${data['price']} دینار العراقي' : '${data['price']} IQD'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Notify students of this course
                            IconButton(
                              icon: const Icon(
                                  Icons.notifications_outlined,
                                  color: AppColors.secondary),
                              onPressed: () =>
                                  _sendCourseNotification(
                                      context, doc.id,
                                      locale.isKurdish ? data['title_ku'] ?? data['title_en'] ?? '' : data['title_en'] ?? ''),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit,
                                  color: AppColors.primary),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ManageCourseScreen(
                                      courseId: doc.id),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    title: Text(locale.isKurdish ? 'سڕینەوەی کۆرس' : locale.isArabic ? 'حذف الدورة' : 'Delete Course'),
                                    content: Text(locale.isKurdish
                                        ? 'دڵنیایت لە سڕینەوەی ئەم کۆرسە؟ ئەم کردارە گەرانەوەی نییە.'
                                        : locale.isArabic
                                            ? 'هل أنت متأكد من حذف هذه الدورة؟ لا يمكن التراجع عن هذا الإجراء.'
                                            : 'Are you sure you want to delete this course? This cannot be undone.'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context, false),
                                        child: Text(locale.isKurdish ? 'نەخێر' : locale.isArabic ? 'لا' : 'Cancel'),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                        onPressed: () => Navigator.pop(context, true),
                                        child: Text(locale.isKurdish ? 'سڕینەوە' : locale.isArabic ? 'حذف' : 'Delete',
                                            style: const TextStyle(color: Colors.white)),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  // Step 2: Ask for password
                                  final passwordCtrl = TextEditingController();
                                  bool obscure = true;
                                  String? pwError;
                                  final passwordConfirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (_) => StatefulBuilder(
                                      builder: (ctx, setState) => AlertDialog(
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                        title: Row(children: [
                                          const Icon(Icons.lock_outline, color: Colors.red),
                                          const SizedBox(width: 8),
                                          Text(locale.isKurdish ? 'پشتڕاستکردنەوە' : locale.isArabic ? 'تأكيد الهوية' : 'Confirm Identity'),
                                        ]),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(locale.isKurdish ? 'تکایە وشەی نهێنیەکەت بنووسە' : locale.isArabic ? 'أدخل كلمة مرورك للتأكيد' : 'Enter your password to confirm'),
                                            const SizedBox(height: 12),
                                            TextField(
                                              controller: passwordCtrl,
                                              obscureText: obscure,
                                              decoration: InputDecoration(
                                                labelText: locale.isKurdish ? 'وشەی نهێنی' : locale.isArabic ? 'كلمة المرور' : 'Password',
                                                errorText: pwError,
                                                suffixIcon: IconButton(
                                                  icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
                                                  onPressed: () => setState(() => obscure = !obscure),
                                                ),
                                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                              ),
                                            ),
                                          ],
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, false),
                                            child: Text(locale.isKurdish ? 'پاشگەزبوون' : locale.isArabic ? 'إلغاء' : 'Cancel'),
                                          ),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                            onPressed: () async {
                                              if (passwordCtrl.text.isEmpty) {
                                                setState(() => pwError = locale.isKurdish ? 'وشەی نهێنی داخڵ بکە' : 'Enter password');
                                                return;
                                              }
                                              try {
                                                final user = FirebaseAuth.instance.currentUser!;
                                                final cred = EmailAuthProvider.credential(
                                                  email: user.email!,
                                                  password: passwordCtrl.text,
                                                );
                                                await user.reauthenticateWithCredential(cred);
                                                Navigator.pop(ctx, true);
                                              } catch (e) {
                                                setState(() => pwError = locale.isKurdish ? 'وشەی نهێنی هەڵەیە' : locale.isArabic ? 'كلمة المرور غير صحيحة' : 'Wrong password');
                                              }
                                            },
                                            child: Text(locale.isKurdish ? 'پشتڕاستکردنەوە' : locale.isArabic ? 'تأكيد' : 'Confirm',
                                                style: const TextStyle(color: Colors.white)),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );

                                  if (passwordConfirmed == true) {
                                    // Step 3: Send delete request to admin
                                    final user = FirebaseAuth.instance.currentUser!;
                                    final courseTitle = locale.isKurdish
                                        ? data['title_ku'] ?? data['title_en'] ?? ''
                                        : data['title_en'] ?? '';
                                    await FirebaseFirestore.instance.collection('course_delete_requests').add({
                                      'courseId': doc.id,
                                      'courseTitle': courseTitle,
                                      'instructorId': user.uid,
                                      'instructorEmail': user.email,
                                      'status': 'pending',
                                      'requestedAt': FieldValue.serverTimestamp(),
                                    });
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                        content: Text(locale.isKurdish
                                            ? '✅ داواکاری سڕینەوە نێردرا بۆ ئەدمین'
                                            : locale.isArabic
                                                ? '✅ تم إرسال طلب الحذف إلى المسؤول'
                                                : '✅ Delete request sent to admin'),
                                        backgroundColor: Colors.green,
                                        duration: const Duration(seconds: 3),
                                      ));
                                    }
                                  }
                                }
                              },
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
    );
  }

  void _sendCourseNotification(
      BuildContext context, String courseId, String courseTitle) {
    final titleController =
        TextEditingController(text: 'New update in $courseTitle!');
    final bodyController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Notify $courseTitle قوتابی'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'سەردێڕ'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bodyController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Message',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('هەڵوەشاندنەوە'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.send),
            label: const Text('ناردن'),
            onPressed: () async {
              if (bodyController.text.isEmpty) return;

              // Get enrolled students for this course
              final enrollments = await FirebaseFirestore.instance
                  .collectionGroup('courses')
                  .where(FieldPath.documentId, isEqualTo: courseId)
                  .get();

              for (final doc in enrollments.docs) {
                final userId =
                    doc.reference.parent.parent?.id;
                if (userId == null) continue;

                await FirebaseFirestore.instance
                    .collection('notifications')
                    .add({
                  'userId': userId,
                  'title': titleController.text.trim(),
                  'body': bodyController.text.trim(),
                  'type': 'new_course',
                  'courseId': courseId,
                  'isRead': false,
                  'createdAt': FieldValue.serverTimestamp(),
                });
              }

              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification sent! 🎉'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _statCard(
      String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color)),
            Text(title,
                style: const TextStyle(
                    fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _actionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(title,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
