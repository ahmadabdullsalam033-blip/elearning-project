import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/t.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final theme = context.watch<ThemeProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/home'),
        ),title: Text(locale.tr('profile'))),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .snapshots(),
        builder: (context, snapshot) {
          final data =
              snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final role = data['role'] ?? 'student';
          final isInstructor = role == 'instructor';
          final isAdmin = role == 'admin';
          final name = data['name'] ?? user?.email ?? '';
          final photoUrl = data['photo'] ?? '';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Avatar
                GestureDetector(
                  onTap: () => context.go('/edit-profile'),
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundImage: photoUrl.isNotEmpty
                            ? NetworkImage(photoUrl)
                            : null,
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        child: photoUrl.isEmpty
                            ? const Icon(Icons.person,
                                size: 50, color: AppColors.primary)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 28, height: 28,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt,
                              color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(name,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                Text(user?.email ?? '',
                    style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 8),
                if (isAdmin)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.shield,
                            color: Colors.red, size: 16),
                        const SizedBox(width: 4),
                        const Text('Admin',
                            style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),

                // Menu items
                if (isAdmin)
                  _tile(context,
                    icon: Icons.admin_panel_settings,
                    title: locale.isKurdish ? 'داشبۆردی بەڕێوەبەر' : locale.isArabic ? 'لوحة الإدارة' : 'Admin Dashboard',
                    color: Colors.red,
                    onTap: () => context.go('/admin'),
                  ),
                if (isInstructor || isAdmin)
                  _tile(context,
                    icon: Icons.school_outlined,
                    title: locale.isKurdish ? 'پانێلی مامۆستا' : locale.isArabic ? 'لوحة المدرب' : 'Instructor Panel',
                    onTap: () => context.go('/instructor'),
                  ),
                _tile(context,
                  icon: Icons.person_outline,
                  title: locale.isKurdish ? 'دەستکاریکردنی پرۆفایل' : locale.isArabic ? 'تعديل الملف' : 'Edit Profile',
                  onTap: () => context.go('/edit-profile'),
                ),
                _tile(context,
                  icon: Icons.book_outlined,
                  title: locale.isKurdish ? 'فێربوونەکەم' : locale.isArabic ? 'تعلمي' : 'My Learning',
                  onTap: () => context.go('/my-learning?from=profile'),
                ),
                _tile(context,
                  icon: Icons.chat_outlined,
                  title: locale.isKurdish ? 'چات' : locale.isArabic ? 'الدردشة' : 'Chat',
                  onTap: () => context.go('/chat', extra: 'profile'),
                ),
                _tile(context,
                  icon: Icons.bookmark_outlined,
                  title: locale.isKurdish ? 'پاراستووەکانم' : locale.isArabic ? 'المحفوظات' : 'Bookmarks',
                  onTap: () => context.go('/bookmarks', extra: 'profile'),
                ),
                _tile(context,
                  icon: Icons.workspace_premium_outlined,
                  title: locale.isKurdish ? 'بەڵگەنامەکانم' : locale.isArabic ? 'شهاداتي' : 'My Certificates',
                  onTap: () {},
                ),

                // Language selector
                _tile(context,
                  icon: Icons.language,
                  title: locale.isKurdish ? 'زمان' : locale.isArabic ? 'اللغة' : 'Language',
                  trailing: Text(locale.currentLanguageName),
                  onTap: () {
                    _showLanguageSheet(context, locale);
                  },
                ),

                // Dark mode
                _tile(context,
                  icon: Icons.dark_mode_outlined,
                  title: locale.isKurdish ? 'دۆخی تاریک' : locale.isArabic ? 'الوضع الداكن' : 'Dark Mode',
                  trailing: Switch(
                    value: theme.isDark,
                    onChanged: (_) => theme.toggleTheme(),
                    activeThumbColor: AppColors.primary,
                  ),
                  onTap: () => theme.toggleTheme(),
                ),

                // Logout
                _tile(context,
                  icon: Icons.logout,
                  title: locale.isKurdish ? 'چوونەدەرەوە' : locale.isArabic ? 'تسجيل الخروج' : 'Logout',
                  color: AppColors.error,
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) context.go('/landing');
                  },
                ),
                // Delete account
                _tile(context,
                  icon: Icons.delete_forever,
                  title: locale.isKurdish ? 'سڕینەوەی هەژمار' : locale.isArabic ? 'حذف الحساب' : 'Delete Account',
                  color: Colors.red.shade900,
                  onTap: () => _showDeleteDialog(context, locale),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, LocaleProvider locale) {
    final reasons = locale.isKurdish
        ? ['ناخۆشم لە ئەپەکە', 'زۆر گران بوو', 'کۆرسەکان باش نەبوون', 'هەژمارێکی تر دەسەلمێنم', 'هۆکاری تر']
        : locale.isArabic
            ? ['لست راضياً عن التطبيق', 'الأسعار مرتفعة', 'الدورات غير مناسبة', 'لدي حساب آخر', 'سبب آخر']
            : ['Not satisfied with the app', 'Too expensive', 'Courses not suitable', 'I have another account', 'Other reason'];

    String? selectedReason;
    final otherController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red.shade700),
              const SizedBox(width: 8),
              Expanded(child: Text(
                locale.isKurdish ? 'سڕینەوەی هەژمار' : locale.isArabic ? 'حذف الحساب' : 'Delete Account',
                style: TextStyle(color: Colors.red.shade700, fontSize: 16),
              )),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  locale.isKurdish
                      ? 'تکایە هۆکاری سڕینەوەی هەژمارەکەت هەڵبژێرە. داواکارییەکەت بۆ ئەدمین دەنێردرێت و دوای پەسەندکردن هەژمارەکەت دەسڕێتەوە.'
                      : locale.isArabic
                          ? 'يرجى اختيار سبب حذف حسابك. سيتم إرسال طلبك إلى المسؤول وبعد الموافقة سيتم حذف حسابك.'
                          : 'Please select a reason for deleting your account. Your request will be sent to admin and after approval your account will be deleted.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                ...reasons.map((reason) => RadioListTile<String>(
                  value: reason,
                  groupValue: selectedReason,
                  onChanged: (v) => setState(() => selectedReason = v),
                  title: Text(reason, style: const TextStyle(fontSize: 13)),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  activeColor: Colors.red.shade700,
                )),
                if (selectedReason == reasons.last) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: otherController,
                    decoration: InputDecoration(
                      hintText: locale.isKurdish ? 'هۆکارەکەت بنووسە...' : locale.isArabic ? 'اكتب سببك...' : 'Write your reason...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.all(10),
                    ),
                    maxLines: 3,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(locale.isKurdish ? 'پاشگەزبوون' : locale.isArabic ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: selectedReason == null ? null : () async {
                final user = FirebaseAuth.instance.currentUser;
                if (user == null) return;
                final reason = selectedReason == reasons.last && otherController.text.isNotEmpty
                    ? otherController.text.trim()
                    : selectedReason!;
                await FirebaseFirestore.instance.collection('delete_requests').add({
                  'userId': user.uid,
                  'email': user.email,
                  'reason': reason,
                  'status': 'pending',
                  'requestedAt': FieldValue.serverTimestamp(),
                });
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(
                      locale.isKurdish
                          ? '✅ داواکارییەکەت نێردرا. دوای پەسەندکردنی ئەدمین هەژمارەکەت دەسڕێتەوە.'
                          : locale.isArabic
                              ? '✅ تم إرسال طلبك. سيتم حذف حسابك بعد موافقة المسؤول.'
                              : '✅ Request sent. Your account will be deleted after admin approval.',
                    ),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 4),
                  ));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
              child: Text(
                locale.isKurdish ? 'داواکاری ناردن' : locale.isArabic ? 'إرسال الطلب' : 'Send Request',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSheet(BuildContext context, LocaleProvider locale) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final loc = ctx.read<LocaleProvider>();
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(locale.tr('language'),
                  style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                _langTile(ctx, locale, 'ku', 'کوردی', '🏳'),
                _langTile(ctx, locale, 'en', 'English', '🇬🇧'),
                _langTile(ctx, locale, 'ar', 'العربية', '🇸🇦'),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _langTile(BuildContext context, LocaleProvider locale,
      String code, String name, String flag) {
    final isSelected = locale.locale.languageCode == code;
    return GestureDetector(
      onTap: () async {
        await locale.setLocale(Locale(code));
        if (context.mounted) Navigator.pop(context);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withOpacity(0.1)
              : Colors.grey.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Kurdish uses flag image, others use emoji
            code == 'ku'
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.asset(
                      'assets/images/kurdistan_flag.png',
                      width: 32, height: 24,
                      fit: BoxFit.cover,
                    ),
                  )
                : Text(flag, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 16),
            Text(name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.primary : Colors.black87,
              ),
            ),
            const Spacer(),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColors.primary),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
    Color? color,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color ?? AppColors.primary),
        title: Text(title,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w500)),
        trailing: trailing ?? const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
