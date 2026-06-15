import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';

class AdminInstructorsScreen extends StatefulWidget {
  const AdminInstructorsScreen({super.key});
  @override
  State<AdminInstructorsScreen> createState() => _AdminInstructorsScreenState();
}

class _AdminInstructorsScreenState extends State<AdminInstructorsScreen> {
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
        backgroundColor: const Color(0xFF0061AF),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/admin'),
        ),
        title: Text(locale.isKurdish ? 'بەڕێوەبردنی مامۆستایان' : locale.isArabic ? 'إدارة المدرسين' : 'Manage Instructors'),
      ),
      body: Column(
        children: [
          // Stats bar
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').where('isInstructor', isEqualTo: true).snapshots(),
            builder: (context, snap) {
              final total = snap.data?.docs.length ?? 0;
              final featured = snap.data?.docs.where((d) => (d.data() as Map)['featuredOnHome'] == true).length ?? 0;
              return Container(
                padding: const EdgeInsets.all(16),
                color: const Color(0xFF0061AF).withOpacity(0.05),
                child: Row(
                  children: [
                    _statChip(locale.isKurdish ? 'کۆی مامۆستایان' : 'Total', total.toString(), Colors.blue),
                    const SizedBox(width: 12),
                    _statChip(locale.isKurdish ? 'چالاک' : 'Featured', featured.toString(), Colors.green),
                    const SizedBox(width: 12),
                    _statChip(locale.isKurdish ? 'ناچالاک' : 'Hidden', (total - featured).toString(), Colors.grey),
                  ],
                ),
              );
            },
          ),
          // Search
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: locale.isKurdish ? 'گەڕان...' : locale.isArabic ? 'بحث...' : 'Search...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF0061AF)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                filled: true, fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          // List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').where('isInstructor', isEqualTo: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = (snapshot.data?.docs ?? []).where((doc) {
                  if (_searchQuery.isEmpty) return true;
                  final data = doc.data() as Map<String, dynamic>;
                  return (data['name'] ?? '').toString().toLowerCase().contains(_searchQuery) ||
                      (data['email'] ?? '').toString().toLowerCase().contains(_searchQuery);
                }).toList();

                if (docs.isEmpty) {
                  return Center(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.person_off, size: 60, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text(locale.isKurdish ? 'هیچ مامۆستایەک نەدۆزرایەوە' : 'No instructors found',
                        style: TextStyle(color: Colors.grey.shade500)),
                    ]),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final isFeatured = data['disabled'] != true;
                    final name = data['name'] ?? data['email'] ?? '';
                    final email = data['email'] ?? '';
                    final photo = data['photo'] ?? '';
                    final phone = data['phone'] ?? '';
                    final city = data['city'] ?? '';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isFeatured ? Colors.green.shade300 : Colors.grey.shade200,
                          width: isFeatured ? 1.5 : 0.5,
                        ),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            // Photo
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 28,
                                  backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                                  backgroundColor: const Color(0xFF0061AF),
                                  child: photo.isEmpty ? Text(
                                    name.isNotEmpty ? name[0].toUpperCase() : 'I',
                                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                                  ) : null,
                                ),
                                if (isFeatured)
                                  Positioned(
                                    bottom: 0, right: 0,
                                    child: Container(
                                      width: 18, height: 18,
                                      decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                                      child: const Icon(Icons.check, color: Colors.white, size: 12),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            // Info
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text(email, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                                  if (phone.isNotEmpty)
                                    Text(phone, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                                  if (city.isNotEmpty)
                                    Row(children: [
                                      Icon(Icons.location_on, size: 11, color: Colors.grey.shade400),
                                      const SizedBox(width: 2),
                                      Text(city, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                                    ]),
                                  const SizedBox(height: 6),
                                  // Disabled badge
                                  if (data['disabled'] == true)
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 4),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.red.shade200)),
                                      child: Text(locale.isKurdish ? '🚫 ناچالاک کراوە' : locale.isArabic ? '🚫 معطّل' : '🚫 Account Disabled',
                                        style: TextStyle(fontSize: 10, color: Colors.red.shade700, fontWeight: FontWeight.w600)),
                                    ),
                                  // Status badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isFeatured ? Colors.green.shade50 : Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: isFeatured ? Colors.green.shade300 : Colors.grey.shade300),
                                    ),
                                    child: Text(
                                      isFeatured
                                          ? (locale.isKurdish ? '✅ چالاک - دیار بە سەر پەڕەی سەرەکی' : locale.isArabic ? '✅ مفعّل - يظهر في الصفحة الرئيسية' : '✅ Enabled - Visible on home page')
                                          : (locale.isKurdish ? '🔴 ناچالاک - نادیار بە سەر پەڕەی سەرەکی' : locale.isArabic ? '🔴 معطّل - لا يظهر في الصفحة الرئيسية' : '🔴 Disabled - Hidden from home page'),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: isFeatured ? Colors.green.shade700 : Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Toggle
                            Switch(
                              value: isFeatured,
                              activeColor: Colors.green,
                              onChanged: (val) async {
                                await doc.reference.update({'disabled': !val});
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text(val
                                        ? (locale.isKurdish ? '✅ $name زیادکرا بۆ پەڕەی سەرەکی' : '✅ $name added to home page')
                                        : (locale.isKurdish ? '🔴 $name لابرا لە پەڕەی سەرەکی' : '🔴 $name removed from home page')),
                                    backgroundColor: val ? Colors.green : Colors.grey,
                                    duration: const Duration(seconds: 2),
                                  ));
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
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(children: [
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: TextStyle(fontSize: 11, color: color)),
        ]),
      ),
    );
  }
}
