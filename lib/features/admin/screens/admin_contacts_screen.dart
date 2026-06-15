import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdminContactsScreen extends StatelessWidget {
  const AdminContactsScreen({super.key});

  void _showReplyDialog(BuildContext context, String docId, Map<String, dynamic> data) {
    final replyCtrl = TextEditingController(text: data['reply'] ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('وەڵامدانەوە بۆ ' + (data['name'] ?? ''), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
            child: Text(data['message'] ?? '', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: replyCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'وەڵامەکەت بنووسە...',
              filled: true,
              fillColor: const Color(0xFFF5F7FA),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('داخستن')),
          ElevatedButton(
            onPressed: () async {
              if (replyCtrl.text.isEmpty) return;
              await FirebaseFirestore.instance.collection('contacts').doc(docId).update({
                'reply': replyCtrl.text.trim(),
                'repliedAt': FieldValue.serverTimestamp(),
                'status': 'replied',
              });
              // Send email to user
              try {
                await http.post(
                  Uri.parse('https://sheekar-upload.ahmadabdullsalam033.workers.dev?key=sheekar2025secretkey&action=sendEmail'),
                  headers: {'Content-Type': 'application/json'},
                  body: json.encode({
                    'to': data['email'] ?? '',
                    'name': data['name'] ?? '',
                    'subject': 'وەڵامی پەیوەندیەکەت - شیکار ئەکادیمی',
                    'message': replyCtrl.text.trim(),
                  }),
                );
              } catch(e) {
                debugPrint('Email error: ' + e.toString());
              }
              // Send notification to user if they have userId
              if (data['userId'] != null) {
                await FirebaseFirestore.instance.collection('notifications').add({
                  'userId': data['userId'],
                  'title': 'وەڵامی پەیوەندیەکەت',
                  'body': replyCtrl.text.trim(),
                  'isRead': false,
                  'createdAt': FieldValue.serverTimestamp(),
                  'type': 'contact_reply',
                });
              }
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0061AF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('ناردن', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000D6B),
        title: const Text('پەیوەندیەکان', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('contacts').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.inbox_rounded, size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              Text('هیچ پەیوەندییەک نییە', style: TextStyle(color: Colors.grey.shade400, fontSize: 16)),
            ]),
          );
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;
              final isReplied = data['status'] == 'replied';
              final time = data['createdAt'] as Timestamp?;
              final timeStr = time != null
                ? time.toDate().day.toString() + '/' + time.toDate().month.toString() + '/' + time.toDate().year.toString()
                : '';
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isReplied ? Colors.green.withOpacity(0.3) : Colors.orange.withOpacity(0.3)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                ),
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: isReplied ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                          shape: BoxShape.circle),
                        child: Icon(Icons.person_rounded, color: isReplied ? Colors.green : Colors.orange, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(data['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(data['email'] ?? '', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isReplied ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20)),
                          child: Text(isReplied ? 'وەڵامدرایەوە' : 'چاوەڕوان',
                            style: TextStyle(fontSize: 10, color: isReplied ? Colors.green : Colors.orange, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 4),
                        Text(timeStr, style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
                      ]),
                    ]),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    color: const Color(0xFFF5F7FA),
                    child: Text(data['message'] ?? '', style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                  ),
                  if (isReplied && data['reply'] != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      color: Colors.green.withOpacity(0.05),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.reply_rounded, color: Colors.green, size: 16),
                        const SizedBox(width: 8),
                        Expanded(child: Text(data['reply'] ?? '', style: const TextStyle(fontSize: 13, color: Colors.green))),
                      ]),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(children: [
                      Expanded(child: OutlinedButton.icon(
                        icon: const Icon(Icons.reply_rounded, size: 16),
                        label: Text(isReplied ? 'گۆڕینی وەڵام' : 'وەڵامدانەوە', style: const TextStyle(fontSize: 12)),
                        onPressed: () => _showReplyDialog(context, doc.id, data),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0061AF),
                          side: const BorderSide(color: Color(0xFF0061AF)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 8)),
                      )),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                        onPressed: () => FirebaseFirestore.instance.collection('contacts').doc(doc.id).delete(),
                      ),
                    ]),
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
