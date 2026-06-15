import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import 'admin_users_screen.dart';
import 'admin_courses_screen.dart';
import 'admin_partners_screen.dart';
import 'admin_app_texts_screen.dart';
import 'admin_payments_screen.dart';
import 'admin_contacts_screen.dart';
import '../../../features/analytics/screens/analytics_screen.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/profile'),
        ),
        title: Text(locale.tr('admin_dashboard')),
        actions: [
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats
            Text(locale.tr('overview'),
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                _statCard(locale.isKurdish ? 'بەکارهێنەران' : locale.isArabic ? 'المستخدمين' : 'Users', Icons.people,
                    AppColors.primary,
                    FirebaseFirestore.instance
                        .collection('users')
                        .snapshots()),
                const SizedBox(width: 12),
                _statCard(locale.isKurdish ? 'کۆرسەکان' : locale.isArabic ? 'الدورات' : 'Courses', Icons.book,
                    AppColors.secondary,
                    FirebaseFirestore.instance
                        .collection('courses')
                        .snapshots()),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _statCard(locale.isKurdish ? 'پارەدانەکان' : locale.isArabic ? 'المدفوعات' : 'Payments', Icons.payment,
                    AppColors.success,
                    FirebaseFirestore.instance
                        .collection('payments')
                        .snapshots()),
                const SizedBox(width: 12),
                _statCard(locale.isKurdish ? 'ئاگادارکردنەوەکان' : locale.isArabic ? 'الإشعارات' : 'Notifications',
                    Icons.notifications,
                    Colors.orange,
                    FirebaseFirestore.instance
                        .collection('notifications')
                        .snapshots()),
              ],
            ),
            const SizedBox(height: 24),

            // Delete Requests Button
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('delete_requests')
                  .where('status', isEqualTo: 'pending')
                  .snapshots(),
              builder: (context, snapshot) {
                final requests = snapshot.data?.docs ?? [];
                if (requests.isEmpty) return GestureDetector(
                  onTap: () => context.go('/admin/delete-requests'),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
                    child: Row(children: [
                      const Icon(Icons.delete_forever, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(locale.isKurdish ? 'هیچ داواکارییەکی سڕینەوە نییە' : 'No pending delete requests', style: TextStyle(color: Colors.grey.shade500)),
                      const Spacer(),
                      const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                    ]),
                  ),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.delete_forever, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        locale.isKurdish ? 'داواکاریەکانی سڕینەوەی هەژمار' : locale.isArabic ? 'طلبات حذف الحساب' : 'Delete Requests',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.red),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                        child: Text('\${requests.length}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    ...requests.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.person, color: Colors.red, size: 18),
                              const SizedBox(width: 8),
                              Expanded(child: Text(data['email'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                            ]),
                            const SizedBox(height: 6),
                            Text(
                              '${locale.isKurdish ? "هۆکار" : locale.isArabic ? "السبب" : "Reason"}: ${data["reason"] ?? ""}',
                              style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                            ),
                            const SizedBox(height: 10),
                            Row(children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, minimumSize: const Size(0, 36)),
                                  onPressed: () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (_) => AlertDialog(
                                        title: Text(locale.isKurdish ? 'دڵنیایی' : 'Confirm'),
                                        content: Text(locale.isKurdish ? 'دڵنیایت لە سڕینەوەی ئەم هەژمارە؟' : locale.isArabic ? 'هل أنت متأكد؟' : 'Sure you want to delete this account?'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(locale.isKurdish ? 'نەخێر' : 'No')),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                            onPressed: () => Navigator.pop(context, true),
                                            child: Text(locale.isKurdish ? 'بەڵێ' : 'Yes', style: const TextStyle(color: Colors.white)),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed == true) {
                                      final userId = data['userId'];
                                      await FirebaseFirestore.instance.collection('users').doc(userId).delete();
                                      await doc.reference.update({'status': 'approved', 'approvedAt': FieldValue.serverTimestamp()});
                                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(locale.isKurdish ? '✅ هەژمار سڕایەوە' : '✅ Account deleted'), backgroundColor: Colors.green),
                                      );
                                    }
                                  },
                                  child: Text(locale.isKurdish ? 'پەسەندکردن' : locale.isArabic ? 'قبول' : 'Approve', style: const TextStyle(color: Colors.white, fontSize: 12)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), side: const BorderSide(color: Colors.grey)),
                                  onPressed: () async {
                                    await doc.reference.update({'status': 'rejected'});
                                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(locale.isKurdish ? 'داواکاری ڕەتکرایەوە' : 'Rejected')),
                                    );
                                  },
                                  child: Text(locale.isKurdish ? 'ڕەتکردنەوە' : locale.isArabic ? 'رفض' : 'Reject', style: const TextStyle(fontSize: 12)),
                                ),
                              ),
                            ]),
                          ],
                        ),
                      );
                    }),
                    GestureDetector(
                      onTap: () => context.go('/admin/delete-requests'),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Center(child: Text(
                          locale.isKurdish ? 'بینینی هەموو داواکاریەکان' : locale.isArabic ? 'عرض جميع الطلبات' : 'View All Requests',
                          style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 13),
                        )),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                );
              },
            ),
            // Course Delete Requests
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('course_delete_requests')
                  .where('status', isEqualTo: 'pending')
                  .snapshots(),
              builder: (context, snapshot) {
                final requests = snapshot.data?.docs ?? [];
                if (requests.isEmpty) return const SizedBox();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Row(children: [
                      const Icon(Icons.delete_sweep, color: Colors.orange, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        locale.isKurdish ? 'داواکاریەکانی سڕینەوەی کۆرس' : locale.isArabic ? 'طلبات حذف الدورات' : 'Course Delete Requests',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.orange),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(20)),
                        child: Text('\${requests.length}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    ...requests.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.book, color: Colors.orange, size: 18),
                              const SizedBox(width: 8),
                              Expanded(child: Text(data['courseTitle'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                            ]),
                            const SizedBox(height: 4),
                            Text(
                              '\${locale.isKurdish ? "مامۆستا" : locale.isArabic ? "المدرب" : "Instructor"}: \${data["instructorEmail"] ?? ""}',
                              style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                            ),
                            const SizedBox(height: 10),
                            Row(children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, minimumSize: const Size(0, 36)),
                                  onPressed: () async {
                                    await FirebaseFirestore.instance.collection('courses').doc(data['courseId']).delete();
                                    await doc.reference.update({'status': 'approved', 'approvedAt': FieldValue.serverTimestamp()});
                                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(locale.isKurdish ? '✅ کۆرس سڕایەوە' : '✅ Course deleted'), backgroundColor: Colors.green),
                                    );
                                  },
                                  child: Text(locale.isKurdish ? 'پەسەندکردن و سڕینەوە' : locale.isArabic ? 'قبول والحذف' : 'Approve & Delete',
                                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), side: const BorderSide(color: Colors.grey)),
                                  onPressed: () async {
                                    await doc.reference.update({'status': 'rejected'});
                                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(locale.isKurdish ? 'داواکاری ڕەتکرایەوە' : 'Rejected')),
                                    );
                                  },
                                  child: Text(locale.isKurdish ? 'ڕەتکردنەوە' : locale.isArabic ? 'رفض' : 'Reject', style: const TextStyle(fontSize: 12)),
                                ),
                              ),
                            ]),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            // Quick Actions
            Text(locale.tr('manage'),
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _actionTile(
              context,
              icon: Icons.people,
              title: locale.isKurdish ? 'بەڕێوەبردنی بەکارهێنەران' : locale.isArabic ? 'إدارة المستخدمين' : 'Manage Users',
              subtitle: locale.isKurdish ? 'بینین، دەستکاری، بەندکردن' : locale.isArabic ? 'عرض، تعديل، حظر' : 'View, edit, ban users',
              color: AppColors.primary,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AdminUsersScreen()),
              ),
            ),
            _actionTile(
              context,
              icon: Icons.book,
              title: locale.isKurdish ? 'بەڕێوەبردنی کۆرسەکان' : locale.isArabic ? 'إدارة الدورات' : 'Manage Courses',
              subtitle: locale.isKurdish ? 'بینین، دەستکاری، سڕینەوە' : locale.isArabic ? 'عرض، تعديل، حذف' : 'View, edit, delete courses',
              color: AppColors.secondary,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AdminCoursesScreen())),
            ),
            _actionTile(
              context,
              icon: Icons.business_rounded,
              title: locale.isKurdish ? 'پارتنەرەکان' : locale.isArabic ? 'الشركاء' : 'Partners',
              subtitle: locale.isKurdish ? 'لۆگۆی پارتنەرەکان' : locale.isArabic ? 'شعارات الشركاء' : 'Partner Logos',
              color: const Color(0xFF0061AF),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AdminPartnersScreen())),
            ),
            _actionTile(
              context,
              icon: Icons.text_fields_rounded,
              title: locale.isKurdish ? 'تێکستەکان' : locale.isArabic ? 'النصوص' : 'App Texts',
              subtitle: locale.isKurdish ? 'دەربارە، شوێن، هەواڵ' : locale.isArabic ? 'عن، الموقع، الأخبار' : 'About, Location, News',
              color: Colors.teal,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AdminAppTextsScreen())),
            ),
            _actionTile(
              context,
              icon: Icons.payment,
              title: locale.isKurdish ? 'پارەدانەکان' : locale.isArabic ? 'المدفوعات' : locale.isKurdish ? 'پارەدانەکان' : locale.isArabic ? 'المدفوعات' : 'Payments',
              subtitle: locale.isKurdish ? 'هەموو مامەڵەکان' : locale.isArabic ? 'جميع المعاملات' : 'View all transactions',
              color: AppColors.success,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AdminPaymentsScreen()),
              ),
            ),
            _actionTile(
              context,
              icon: Icons.contact_mail_rounded,
              title: locale.isKurdish ? 'پەیوەندیەکان' : locale.isArabic ? 'الرسائل' : 'Contact Messages',
              subtitle: locale.isKurdish ? 'پەیامەکانی بەکارهێنەران' : locale.isArabic ? 'رسائل المستخدمين' : 'User messages',
              color: const Color(0xFF0061AF),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminContactsScreen())),
            ),
            _actionTile(
              context,
              icon: Icons.notifications_active,
              title: locale.isKurdish ? 'ناردنی ئاگادارکردنەوە' : locale.isArabic ? 'إرسال إشعار' : 'Send Notification',
              subtitle: locale.isKurdish ? 'ئاگادارکردنەوەی هەموو بەکارهێنەران' : locale.isArabic ? 'إشعار جميع المستخدمين' : 'Notify all users',
              color: Colors.orange,
              onTap: () => _sendNotification(context),
            ),
            _actionTile(
              context,
              icon: Icons.bar_chart,
              title: locale.isKurdish ? 'ئانالیتیکس' : locale.isArabic ? 'الإحصاءات' : 'Analytics',
              subtitle: locale.isKurdish ? 'ئامارەکانی ئەپ' : locale.isArabic ? 'إحصاءات التطبيق' : 'View app statistics',
              color: Colors.purple,
              onTap: () => _showAnalytics(context),
            ),
            _actionTile(
              context,
              icon: Icons.newspaper_rounded,
              title: locale.isKurdish ? 'بەڕێوەبردنی هەواڵەکان' : locale.isArabic ? 'إدارة الأخبار' : 'Manage News',
              subtitle: locale.isKurdish ? 'زیادکردن و دەستکاریکردنی هەواڵ' : 'Add and edit news items',
              color: Colors.teal,
              onTap: () => context.go('/admin/news'),
            ),
            _actionTile(
              context,
              icon: Icons.bar_chart_rounded,
              title: locale.isKurdish ? 'ئامارەکانی لاپەڕە' : locale.isArabic ? 'إحصاءات الصفحة' : 'Landing Stats',
              subtitle: locale.isKurdish ? 'کۆرس، قوتابی، مامۆستا، ڕیتینگ' : 'Edit stats numbers',
              color: Colors.teal,
              onTap: () => context.go('/admin/stats'),
            ),
            _actionTile(
              context,
              icon: Icons.share_rounded,
              title: locale.isKurdish ? 'میدیای کۆمەڵایەتی' : locale.isArabic ? 'وسائل التواصل' : 'Social Media',
              subtitle: locale.isKurdish ? 'بەستەرەکانی میدیای کۆمەڵایەتی' : locale.isArabic ? 'روابط التواصل الاجتماعي' : 'Manage social media links',
              color: Colors.blue,
              onTap: () => context.go('/admin/social-media'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(
    String title,
    IconData icon,
    Color color,
    Stream<QuerySnapshot> stream,
  ) {
    return Expanded(
      child: StreamBuilder<QuerySnapshot>(
        stream: stream,
        builder: (context, snapshot) {
          final count = snapshot.data?.docs.length ?? 0;
          return Container(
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
                Text('$count',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: color)),
                Text(title,
                    style: const TextStyle(
                        fontSize: 12, color: Colors.grey)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _actionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void _sendNotification(BuildContext context) {
    final locale = context.read<LocaleProvider>();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(locale.isKurdish ? 'ناردنی ئاگادارکردنەوە' : locale.isArabic ? 'إرسال إشعار' : 'Send Notification'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // All users option
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFF0061AF).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.people, color: Color(0xFF0061AF)),
              ),
              title: Text(locale.isKurdish ? 'هەموو بەکارهێنەران' : locale.isArabic ? 'جميع المستخدمين' : 'All Users'),
              subtitle: Text(locale.isKurdish ? 'بۆ هەموو بەکارهێنەران بنێرە' : locale.isArabic ? 'إرسال لجميع المستخدمين' : 'Send to everyone'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () {
                Navigator.pop(context);
                _showNotificationForm(context, sendToAll: true);
              },
            ),
            const Divider(),
            // Custom users option
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.purple.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.person_search, color: Colors.purple),
              ),
              title: Text(locale.isKurdish ? 'بەکارهێنەری دیاریکراو' : locale.isArabic ? 'مستخدمون محددون' : 'Custom Users'),
              subtitle: Text(locale.isKurdish ? 'بەکارهێنەرێک یان زیاتر هەڵبژێرە' : locale.isArabic ? 'اختر مستخدمًا أو أكثر' : 'Select specific users'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () {
                Navigator.pop(context);
                _showUserPickerForNotification(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(locale.isKurdish ? 'داخستن' : locale.isArabic ? 'إغلاق' : 'Close'),
          ),
        ],
      ),
    );
  }

  void _showNotificationForm(BuildContext context, {bool sendToAll = false, List<Map<String, dynamic>> selectedUsers = const []}) {
    final locale = context.read<LocaleProvider>();
    final titleController = TextEditingController();
    final bodyController = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Icon(sendToAll ? Icons.people : Icons.person, color: const Color(0xFF0061AF)),
          const SizedBox(width: 8),
          Expanded(child: Text(
            sendToAll
                ? (locale.isKurdish ? 'ناردن بۆ هەموو' : locale.isArabic ? 'إرسال للجميع' : 'Send to All')
                : (locale.isKurdish ? 'ناردن بۆ ${selectedUsers.length} بەکارهێنەر' : 'Send to ${selectedUsers.length} users'),
            style: const TextStyle(fontSize: 15),
          )),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!sendToAll && selectedUsers.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(10)),
                child: Wrap(
                  spacing: 6,
                  children: selectedUsers.map((u) => Chip(
                    label: Text(u['name'] ?? u['email'] ?? '', style: const TextStyle(fontSize: 11)),
                    backgroundColor: Colors.purple.shade100,
                    visualDensity: VisualDensity.compact,
                  )).toList(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: locale.isKurdish ? 'سەردێڕ' : locale.isArabic ? 'العنوان' : 'Title',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bodyController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: locale.isKurdish ? 'ناوەرۆک' : locale.isArabic ? 'المحتوى' : 'Message',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.message),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(locale.isKurdish ? 'پاشگەزبوون' : locale.isArabic ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.send, color: Colors.white),
            label: Text(locale.isKurdish ? 'ناردن' : locale.isArabic ? 'إرسال' : 'Send', style: const TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0061AF)),
            onPressed: () async {
              if (titleController.text.isEmpty) return;
              List<String> userIds = [];
              if (sendToAll) {
                final users = await FirebaseFirestore.instance.collection('users').get();
                userIds = users.docs.map((d) => d.id).toList();
              } else {
                userIds = selectedUsers.map((u) => u['id'] as String).toList();
              }
              for (final uid in userIds) {
                await FirebaseFirestore.instance.collection('notifications').add({
                  'userId': uid,
                  'title': titleController.text.trim(),
                  'body': bodyController.text.trim(),
                  'type': 'general',
                  'isRead': false,
                  'createdAt': FieldValue.serverTimestamp(),
                });
              }
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(locale.isKurdish
                      ? '✅ ئاگادارکردنەوە نێردرا بۆ ' + userIds.length.toString() + ' بەکارهێنەر'
                      : '✅ Sent to ' + userIds.length.toString() + ' users'),
                  backgroundColor: Colors.green,
                ));
              }
            },
          ),
        ],
      ),
    );
  }

  void _showUserPickerForNotification(BuildContext context) {
    final locale = context.read<LocaleProvider>();
    final selected = <String, Map<String, dynamic>>{};
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(locale.isKurdish ? 'بەکارهێنەر هەڵبژێرە' : locale.isArabic ? 'اختر المستخدمين' : 'Select Users'),
          content: SizedBox(
            width: double.maxFinite,
            height: 350,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? [];
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final isSelected = selected.containsKey(doc.id);
                    return CheckboxListTile(
                      value: isSelected,
                      dense: true,
                      title: Text(data['name'] ?? data['email'] ?? '', style: const TextStyle(fontSize: 13)),
                      subtitle: Text(data['email'] ?? '', style: const TextStyle(fontSize: 11)),
                      secondary: CircleAvatar(
                        radius: 16,
                        backgroundColor: const Color(0xFF0061AF),
                        child: Text((data['name'] ?? 'U').substring(0, 1).toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            selected[doc.id] = {'id': doc.id, 'name': data['name'], 'email': data['email']};
                          } else {
                            selected.remove(doc.id);
                          }
                        });
                      },
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(locale.isKurdish ? 'پاشگەزبوون' : 'Cancel')),
            TextButton(
              onPressed: () async {
                final users = await FirebaseFirestore.instance.collection('users').get();
                setState(() {
                  for (final doc in users.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    selected[doc.id] = {'id': doc.id, 'name': data['name'], 'email': data['email']};
                  }
                });
              },
              child: Text(locale.isKurdish ? 'هەموو هەڵبژێرە' : locale.isArabic ? 'تحديد الكل' : 'Select All',
                style: const TextStyle(color: Colors.purple)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
              onPressed: selected.isEmpty ? null : () {
                Navigator.pop(ctx);
                _showNotificationForm(context, sendToAll: false, selectedUsers: selected.values.toList());
              },
              child: Text(
                locale.isKurdish ? 'بەردەوام (' + selected.length.toString() + ')' : 'Continue (' + selected.length.toString() + ')',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _manageFeaturedInstructors(BuildContext context) {
    final locale = context.read<LocaleProvider>();
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(children: [
            const Icon(Icons.star, color: Colors.amber),
            const SizedBox(width: 8),
            Text(locale.isKurdish ? 'مامۆستایە تایبەتەکان' : locale.isArabic ? 'المدرسون المميزون' : 'Featured Instructors',
              style: const TextStyle(fontSize: 16)),
          ]),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('role', isEqualTo: 'instructor')
                  .snapshots(),
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) return Center(
                  child: Text(locale.isKurdish ? 'هیچ مامۆستایەک نییە' : 'No instructors found'),
                );
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final isFeatured = data['featuredOnHome'] == true;
                    final name = data['name'] ?? data['email'] ?? '';
                    final email = data['email'] ?? '';
                    final photo = data['photo'] ?? '';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isFeatured ? Colors.amber.shade50 : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isFeatured ? Colors.amber.shade300 : Colors.grey.shade200),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                          backgroundColor: const Color(0xFF0061AF),
                          child: photo.isEmpty ? Text(name.isNotEmpty ? name[0].toUpperCase() : 'I',
                            style: const TextStyle(color: Colors.white)) : null,
                        ),
                        title: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        subtitle: Text(email, style: const TextStyle(fontSize: 11)),
                        trailing: Switch(
                          value: isFeatured,
                          activeColor: Colors.amber,
                          onChanged: (val) async {
                            await doc.reference.update({'featuredOnHome': val});
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                                content: Text(val
                                    ? (locale.isKurdish ? '⭐ زیادکرا بۆ پەڕەی سەرەکی' : '⭐ Added to home page')
                                    : (locale.isKurdish ? 'لابرا لە پەڕەی سەرەکی' : 'Removed from home page')),
                                backgroundColor: val ? Colors.amber.shade700 : Colors.grey,
                              ));
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(locale.isKurdish ? 'داخستن' : locale.isArabic ? 'إغلاق' : 'Close'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAnalytics(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AnalyticsScreen(),
      ),
    );
  }
}

class _AnalyticsScreen extends StatelessWidget {
  const _AnalyticsScreen();

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(locale.tr('analytics'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(locale.tr('app_statistics'),
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _analyticsCard('Total Users',
                FirebaseFirestore.instance.collection('users')),
            _analyticsCard('Total Courses',
                FirebaseFirestore.instance.collection('courses')),
            _analyticsCard('Total Payments',
                FirebaseFirestore.instance.collection('payments')),
            _analyticsCard(
                'Total Certificates',
                FirebaseFirestore.instance
                    .collection('certificates')),
          ],
        ),
      ),
    );
  }

  Widget _analyticsCard(
      String title, CollectionReference ref) {
    return FutureBuilder<QuerySnapshot>(
      future: ref.get(),
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length ?? 0;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500)),
                Text('$count',
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
              ],
            ),
          ),
        );
      },
    );
  }
}
