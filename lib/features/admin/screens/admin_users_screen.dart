import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(locale.tr('manage_users')),
        backgroundColor: const Color(0xFF0061AF),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade50,
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: locale.isKurdish
                    ? 'گەڕان بە ناو، ئیمەیڵ، ناوی بەکارهێنەر یان ژمارە...'
                    : locale.isArabic
                        ? 'ابحث بالاسم أو البريد أو المستخدم أو الهاتف...'
                        : 'Search by name, email, username or phone...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF0061AF)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No users found'));
                }

                final docs = snapshot.data!.docs.where((doc) {
                  if (_searchQuery.isEmpty) return true;
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toLowerCase();
                  final email = (data['email'] ?? '').toLowerCase();
                  final username = (data['username'] ?? '').toLowerCase();
                  final phone = (data['phone'] ?? '').toLowerCase();
                  return name.contains(_searchQuery) || email.contains(_searchQuery) || username.contains(_searchQuery) || phone.contains(_searchQuery);
                }).toList();

                if (docs.isEmpty) {
                  return Center(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.search_off, size: 64, color: Colors.grey),
                      const SizedBox(height: 12),
                      Text(
                        locale.isKurdish ? 'هیچ ئەنجامێک نەدۆزرایەوە'
                            : locale.isArabic ? 'لا توجد نتائج' : 'No results found',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                    ]),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final role = data['role'] ?? 'student';
                    final isBanned = data['banned'] ?? false;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isBanned ? AppColors.error : AppColors.primary,
                          child: Text(
                            (data['name'] ?? data['email'] ?? 'U').substring(0, 1).toUpperCase(),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(data['name'] ?? data['email'] ?? 'Unknown'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (data['username'] != null && data['username'].toString().isNotEmpty)
                              Text('@${data["username"]}', style: const TextStyle(color: Color(0xFF0061AF), fontSize: 12, fontWeight: FontWeight.w600)),
                            Text(data['email'] ?? '', style: const TextStyle(fontSize: 12)),
                            if (data['phone'] != null && data['phone'].toString().isNotEmpty)
                              Row(children: [
                                const Icon(Icons.phone, size: 11, color: Colors.grey),
                                const SizedBox(width: 3),
                                Text(data["phone"] ?? '', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                              ]),
                            if ((data['city'] ?? '').toString().isNotEmpty)
                              Row(children: [
                                const Icon(Icons.location_on, size: 11, color: Colors.grey),
                                const SizedBox(width: 3),
                                Text('${data["city"] ?? ""}${data["town"] != null && data["town"].toString().isNotEmpty ? " · ${data["town"]}" : ""}', 
                                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
                              ]),
                            if ((data['school'] ?? '').toString().isNotEmpty)
                              Row(children: [
                                const Icon(Icons.school, size: 11, color: Colors.grey),
                                const SizedBox(width: 3),
                                Text(data["school"] ?? '', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                              ]),
                            Row(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: role == 'admin'
                                      ? Colors.purple.shade100
                                      : role == 'instructor'
                                          ? Colors.blue.shade100
                                          : Colors.green.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(role,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: role == 'admin'
                                        ? Colors.purple
                                        : role == 'instructor'
                                            ? Colors.blue
                                            : Colors.green)),
                              ),
                              if (isBanned) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade100,
                                    borderRadius: BorderRadius.circular(10)),
                                  child: const Text('banned',
                                    style: TextStyle(fontSize: 11, color: Colors.red)),
                                ),
                              ],
                            ]),
                          ],
                        ),
                        trailing: PopupMenuButton(
                          itemBuilder: (_) {
                            final isDisabled = data['disabled'] == true;
                            return [
                              PopupMenuItem(
                                value: 'ban',
                                child: Text(isBanned ? 'Unban' : 'Ban')),
                              PopupMenuItem(
                                value: 'disable',
                                child: Row(children: [
                                  Icon(isDisabled ? Icons.visibility : Icons.visibility_off,
                                    size: 18, color: isDisabled ? Colors.green : Colors.orange),
                                  const SizedBox(width: 8),
                                  Text(isDisabled
                                    ? (locale.isKurdish ? 'چالاک بکە' : locale.isArabic ? 'تفعيل' : 'Enable')
                                    : (locale.isKurdish ? 'ناچالاک بکە' : locale.isArabic ? 'تعطيل' : 'Disable'),
                                    style: TextStyle(color: isDisabled ? Colors.green : Colors.orange)),
                                ])),
                              if (role != 'admin') const PopupMenuItem(value: 'admin', child: Text('Make Admin')),
                              if (role != 'admin') const PopupMenuItem(value: 'instructor', child: Text('Make Instructor')),
                              if (role != 'admin') const PopupMenuItem(value: 'student', child: Text('Make Student')),
                              if (role == 'admin') PopupMenuItem(
                                value: 'toggleInstructor',
                                child: Row(children: [
                                  Icon(data['isInstructor'] == true ? Icons.school_outlined : Icons.school,
                                    size: 18, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Text(data['isInstructor'] == true
                                    ? (locale.isKurdish ? 'لابردنی ڕۆڵی مامۆستا' : 'Remove Instructor Role')
                                    : (locale.isKurdish ? 'زیادکردنی ڕۆڵی مامۆستا' : 'Add Instructor Role'),
                                    style: const TextStyle(color: Colors.blue)),
                                ])),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete', style: TextStyle(color: Colors.red))),
                            ];
                          },
                          onSelected: (value) async {
                            switch (value) {
                              case 'ban':
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(doc.id)
                                    .update({'banned': !isBanned});
                                break;
                              case 'disable':
                                final isDisabled = data['disabled'] == true;
                                final updates = {'disabled': !isDisabled};
                                // If disabling, also remove from home page
                                if (!isDisabled) {
                                  updates['featuredOnHome'] = false;
                                }
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(doc.id)
                                    .update(updates);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text(!isDisabled
                                      ? (locale.isKurdish ? '🔴 بەکارهێنەر ناچالاک کرا' : 'User disabled')
                                      : (locale.isKurdish ? '✅ بەکارهێنەر چالاک کرا' : 'User enabled')),
                                    backgroundColor: !isDisabled ? Colors.orange : Colors.green,
                                  ));
                                }
                                break;
                              case 'admin':
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(doc.id)
                                    .update({'role': 'admin'});
                                break;
                              case 'instructor':
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(doc.id)
                                    .update({'role': 'instructor', 'isInstructor': true});
                                break;
                              case 'student':
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(doc.id)
                                    .update({'role': 'student', 'isInstructor': false});
                                break;
                              case 'toggleInstructor':
                                final isInstructor = data['isInstructor'] == true;
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(doc.id)
                                    .update({'isInstructor': !isInstructor});
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text(!isInstructor
                                      ? (locale.isKurdish ? '✅ ڕۆڵی مامۆستا زیادکرا' : 'Instructor role added')
                                      : (locale.isKurdish ? 'ڕۆڵی مامۆستا لابرا' : 'Instructor role removed')),
                                    backgroundColor: !isInstructor ? Colors.blue : Colors.grey,
                                  ));
                                }
                                break;
                              case 'delete':
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(doc.id)
                                    .delete();
                                break;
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
        ],
      ),
    );
  }
}
