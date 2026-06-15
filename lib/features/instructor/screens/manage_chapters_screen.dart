import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';

class ManageChaptersScreen extends StatelessWidget {
  final String courseId;
  const ManageChaptersScreen({super.key, required this.courseId});

  void _showDialog(BuildContext context, {Map<String, dynamic>? existing, String? chapterId}) {
    final kuCtrl = TextEditingController(text: existing?['name_ku'] ?? '');
    final enCtrl = TextEditingController(text: existing?['name_en'] ?? '');
    final arCtrl = TextEditingController(text: existing?['name_ar'] ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(existing != null ? 'دەستکاریکردنی گرووپ' : 'زیادکردنی گرووپی نوێ',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: kuCtrl, textDirection: TextDirection.rtl,
            decoration: const InputDecoration(
              labelText: 'ناوی گرووپ بە کوردی 🇮🇶',
              prefixIcon: Icon(Icons.folder_rounded),
              border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 10),
          TextField(controller: enCtrl,
            decoration: const InputDecoration(
              labelText: 'Group name in English 🌐',
              prefixIcon: Icon(Icons.folder_rounded),
              border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 10),
          TextField(controller: arCtrl, textDirection: TextDirection.rtl,
            decoration: const InputDecoration(
              labelText: 'اسم المجموعة بالعربية 🌍',
              prefixIcon: Icon(Icons.folder_rounded),
              border: OutlineInputBorder(), isDense: true)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('پاشگەزبوون')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0061AF),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              if (kuCtrl.text.trim().isEmpty && enCtrl.text.trim().isEmpty) return;
              final ref = FirebaseFirestore.instance
                  .collection('courses').doc(courseId).collection('chapters');

              if (chapterId != null) {
                await ref.doc(chapterId).update({
                  'name_ku': kuCtrl.text.trim(),
                  'name_en': enCtrl.text.trim(),
                  'name_ar': arCtrl.text.trim(),
                });
              } else {
                // Get next order
                final snap = await ref.get();
                await ref.add({
                  'name_ku': kuCtrl.text.trim(),
                  'name_en': enCtrl.text.trim(),
                  'name_ar': arCtrl.text.trim(),
                  'order': snap.docs.length + 1,
                  'courseId': courseId,
                  'createdAt': FieldValue.serverTimestamp(),
                });
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('پاشەکەوت', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000D6B),
        foregroundColor: Colors.white,
        title: Text(locale.isKurdish ? 'بەڕێوەبردنی گرووپەکان' : locale.isArabic ? 'إدارة المجموعات' : 'Manage Groups',
          style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: Text(locale.isKurdish ? 'گرووپی نوێ' : locale.isArabic ? 'مجموعة جديدة' : 'New Group',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: () => _showDialog(context),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('courses').doc(courseId)
            .collection('chapters').orderBy('order').snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.folder_open_rounded, size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              Text(locale.isKurdish ? 'هیچ گرووپێک نییە' : 'No groups yet',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 16)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: Text(locale.isKurdish ? 'زیادکردنی گرووپ' : 'Add Group',
                  style: const TextStyle(color: Colors.white)),
                onPressed: () => _showDialog(context),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0061AF),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ]),
          );

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;
              final name = locale.isKurdish ? data['name_ku'] ?? data['name_en'] ?? ''
                : locale.isArabic ? data['name_ar'] ?? data['name_en'] ?? ''
                : data['name_en'] ?? data['name_ku'] ?? '';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF0061AF).withOpacity(0.2)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                ),
                child: ListTile(
                  leading: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0061AF).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10)),
                    child: Center(child: Text((i + 1).toString(),
                      style: const TextStyle(color: Color(0xFF0061AF), fontWeight: FontWeight.bold, fontSize: 16))),
                  ),
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('courses').doc(courseId)
                        .collection('lessons').where('chapterId', isEqualTo: doc.id).snapshots(),
                    builder: (ctx, lSnap) {
                      final count = lSnap.data?.docs.length ?? 0;
                      return Text('$count ${locale.isKurdish ? 'وانە' : locale.isArabic ? 'درس' : 'lessons'}',
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 12));
                    },
                  ),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: const Icon(Icons.edit_rounded, color: Color(0xFF0061AF), size: 20),
                      onPressed: () => _showDialog(context, existing: data, chapterId: doc.id),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('سڕینەوەی گرووپ'),
                            content: const Text('دڵنیای؟ وانەکانی ناوەوە دەمێنن بەڵام گرووپ دەسڕێتەوە.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('نەخێر')),
                              TextButton(onPressed: () => Navigator.pop(context, true),
                                child: const Text('بەڵێ', style: TextStyle(color: Colors.red))),
                            ],
                          ));
                        if (confirm == true) await doc.reference.delete();
                      },
                    ),
                  ]),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
