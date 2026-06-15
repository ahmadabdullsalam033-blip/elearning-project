import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';

class AdminNewsScreen extends StatefulWidget {
  const AdminNewsScreen({super.key});
  @override
  State<AdminNewsScreen> createState() => _AdminNewsScreenState();
}

class _AdminNewsScreenState extends State<AdminNewsScreen> {
  void _showAddNewsDialog({Map<String, dynamic>? existing, String? docId}) {
    final locale = context.read<LocaleProvider>();
    final kuCtrl = TextEditingController(text: existing?['text_ku'] ?? '');
    final enCtrl = TextEditingController(text: existing?['text_en'] ?? '');
    final arCtrl = TextEditingController(text: existing?['text_ar'] ?? '');
    String selectedIcon = existing?['icon'] ?? 'star';
    String selectedColor = existing?['color'] ?? 'amber';

    final icons = {'star': Icons.star_rounded, 'people': Icons.people_rounded, 'celebration': Icons.celebration_rounded,
      'school': Icons.school_rounded, 'news': Icons.newspaper_rounded, 'info': Icons.info_rounded};
    final colors = {'amber': Colors.amber, 'blue': const Color(0xFF0061AF), 'green': Colors.green,
      'red': Colors.red, 'purple': Colors.purple, 'orange': Colors.orange};

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(docId != null ? 'دەستکاریکردنی هەواڵ' : 'زیادکردنی هەواڵی نوێ'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: kuCtrl, textDirection: TextDirection.rtl,
              decoration: const InputDecoration(labelText: 'هەواڵ بە کوردی', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: enCtrl,
              decoration: const InputDecoration(labelText: 'News in English', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: arCtrl, textDirection: TextDirection.rtl,
              decoration: const InputDecoration(labelText: 'الخبر بالعربية', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            // Icon picker
            Text('ئایکۆن:', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: icons.entries.map((e) => GestureDetector(
              onTap: () => setState(() => selectedIcon = e.key),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: selectedIcon == e.key ? const Color(0xFF0061AF) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(e.value, color: selectedIcon == e.key ? Colors.white : Colors.grey, size: 24),
              ),
            )).toList()),
            const SizedBox(height: 12),
            // Color picker
            Text('ڕەنگ:', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: colors.entries.map((e) => GestureDetector(
              onTap: () => setState(() => selectedColor = e.key),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: e.value,
                  shape: BoxShape.circle,
                  border: selectedColor == e.key ? Border.all(color: Colors.black, width: 3) : null,
                ),
              ),
            )).toList()),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('پاشگەزبوون')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0061AF)),
              onPressed: () async {
                final data = {
                  'text_ku': kuCtrl.text.trim(),
                  'text_en': enCtrl.text.trim(),
                  'text_ar': arCtrl.text.trim(),
                  'icon': selectedIcon,
                  'color': selectedColor,
                  'createdAt': FieldValue.serverTimestamp(),
                };
                final ref = FirebaseFirestore.instance.collection('news');
                if (docId != null) await ref.doc(docId).update(data);
                else await ref.add(data);
                if (mounted) Navigator.pop(context);
              },
              child: const Text('پاشەکەوت', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0061AF),
        foregroundColor: Colors.white,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded), onPressed: () => context.go('/admin')),
        title: Text(locale.isKurdish ? 'بەڕێوەبردنی هەواڵەکان' : locale.isArabic ? 'إدارة الأخبار' : 'Manage News'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0061AF),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(locale.isKurdish ? 'هەواڵی نوێ' : 'Add News'),
        onPressed: _showAddNewsDialog,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('news').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snap) {
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) return Center(child: Text(locale.isKurdish ? 'هیچ هەواڵێک نییە' : 'No news yet'));
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final data = docs[i].data() as Map<String, dynamic>;
              final text = locale.isKurdish ? data['text_ku'] ?? '' : locale.isArabic ? data['text_ar'] ?? '' : data['text_en'] ?? '';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: ListTile(
                  leading: Icon(Icons.newspaper_rounded, color: const Color(0xFF0061AF)),
                  title: Text(text, style: const TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(data['text_en'] ?? '', style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
                  ]),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Color(0xFF0061AF), size: 20),
                      onPressed: () => _showAddNewsDialog(existing: data, docId: docs[i].id),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('سڕینەوە'),
                            content: const Text('دڵنیایت؟'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('نەخێر')),
                              ElevatedButton(onPressed: () => Navigator.pop(context, true),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                child: const Text('بەڵێ', style: TextStyle(color: Colors.white))),
                            ],
                          ),
                        );
                        if (confirm == true) await docs[i].reference.delete();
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
