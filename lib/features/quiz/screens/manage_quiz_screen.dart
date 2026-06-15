import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'drawing_pad_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';

class ManageQuizScreen extends StatefulWidget {
  final String courseId;
  final String lessonId;
  final String lessonTitle;
  const ManageQuizScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
    required this.lessonTitle,
  });
  @override
  State<ManageQuizScreen> createState() => _ManageQuizScreenState();
}

class _ManageQuizScreenState extends State<ManageQuizScreen> {

  void _showAddQuestionDialog({Map<String, dynamic>? existing, String? docId}) {
    final questionController = TextEditingController(text: existing?['question'] ?? '');
    Uint8List? questionImageBytes;
    String? questionImageBase64 = existing?['questionImage'];
    if (questionImageBase64 != null && questionImageBase64.isNotEmpty) {
      questionImageBytes = base64Decode(questionImageBase64);
    }
    final List<TextEditingController> optionControllers = List.generate(4, (i) {
      final options = List<String>.from(existing?['options'] ?? []);
      return TextEditingController(text: i < options.length ? options[i] : '');
    });
    // Option images
    final List<Uint8List?> optionImageBytes = List.generate(4, (i) {
      final imgs = existing?['optionImages'] as List?;
      if (imgs != null && i < imgs.length && imgs[i] != null && (imgs[i] as String).isNotEmpty) {
        return base64Decode(imgs[i] as String);
      }
      return null;
    });
    int correctAnswer = existing?['correctAnswer'] ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 16, right: 16, top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.95,
            builder: (_, controller) => SingleChildScrollView(
              controller: controller,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Handle
                Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 16),

                // Title
                Row(children: [
                  Container(width: 4, height: 20, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 8),
                  Text(existing != null ? 'دەستکاریکردنی پرسیار' : 'زیادکردنی پرسیاری نوێ',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF000D6B))),
                ]),
                const SizedBox(height: 16),



                // Question text field
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FA),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: TextField(
                    controller: questionController,
                    maxLines: 3,
                    onChanged: (_) => setS(() {}),
                    decoration: InputDecoration(
                      hintText: 'پرسیارەکەت بنووسە...',
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(12),
                      prefixIcon: const Icon(Icons.help_outline_rounded,
                        color: const Color(0xFF0061AF), size: 20),
                    ),
                  ),
                ),


                const SizedBox(height: 12),

                // Math helper buttons

                // Image section
                Row(children: [
                  // Browse image
                  Expanded(child: OutlinedButton.icon(
                    icon: const Icon(Icons.image_rounded, size: 16),
                    label: const Text('وێنە', style: TextStyle(fontSize: 12)),
                    onPressed: () async {
                      final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
                      if (result != null && result.files.first.bytes != null) {
                        setS(() { questionImageBytes = result.files.first.bytes; });
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0061AF),
                      side: const BorderSide(color: Color(0xFF0061AF)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  )),
                  const SizedBox(width: 8),
                  // Drawing pad
                  Expanded(child: OutlinedButton.icon(
                    icon: const Icon(Icons.draw_rounded, size: 16),
                    label: const Text('خێرکێشان', style: TextStyle(fontSize: 12)),
                    onPressed: () async {
                      final result = await Navigator.push<Uint8List>(context,
                        MaterialPageRoute(builder: (_) => DrawingPadScreen(existingImage: questionImageBytes)));
                      if (result != null) setS(() => questionImageBytes = result);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.purple,
                      side: const BorderSide(color: Colors.purple),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  )),
                ]),

                // Image preview
                if (questionImageBytes != null) ...[
                  const SizedBox(height: 8),
                  Stack(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(questionImageBytes!, height: 150, width: double.infinity, fit: BoxFit.contain)),
                    Positioned(top: 4, right: 4,
                      child: GestureDetector(
                        onTap: () => setS(() => questionImageBytes = null),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                          child: const Icon(Icons.close, color: Colors.white, size: 14)))),
                  ]),
                ],
                const SizedBox(height: 16),

                // Options
                Text('بژاردەکان:', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF000D6B))),
                const SizedBox(height: 8),
                ...List.generate(4, (i) {
                  final labels = ['A', 'B', 'C', 'D'];
                  final colors = [Colors.blue, Colors.green, Colors.orange, Colors.red];
                  final optImg = optionImageBytes[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: correctAnswer == i ? colors[i].withOpacity(0.08) : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: correctAnswer == i ? colors[i] : Colors.grey.shade200,
                        width: correctAnswer == i ? 1.5 : 1),
                    ),
                    child: Column(children: [
                      Row(children: [
                        // Correct answer selector
                        GestureDetector(
                          onTap: () => setS(() => correctAnswer = i),
                          child: Container(
                            margin: const EdgeInsets.all(8),
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: correctAnswer == i ? colors[i] : Colors.grey.shade200,
                              shape: BoxShape.circle),
                            child: Center(child: Text(labels[i],
                              style: TextStyle(color: correctAnswer == i ? Colors.white : Colors.grey.shade600,
                                fontWeight: FontWeight.bold, fontSize: 13))),
                          ),
                        ),
                        Expanded(child: TextField(
                          controller: optionControllers[i],
                          decoration: InputDecoration(
                            hintText: 'بژاردەی ${labels[i]} (ئارەزوومەندانە)...',
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                          ),
                        )),
                        // Add/remove image to option
                        if (optImg != null)
                          GestureDetector(
                            onTap: () => setS(() => optionImageBytes[i] = null),
                            child: Container(
                              margin: const EdgeInsets.only(right: 4),
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                              child: const Icon(Icons.close_rounded, color: Colors.red, size: 16),
                            ),
                          ),
                        GestureDetector(
                          onTap: () async {
                            final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
                            if (result != null && result.files.first.bytes != null) {
                              setS(() => optionImageBytes[i] = result.files.first.bytes);
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: optImg != null ? colors[i].withOpacity(0.1) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8)),
                            child: Icon(optImg != null ? Icons.image_rounded : Icons.add_photo_alternate_rounded,
                              color: optImg != null ? colors[i] : Colors.grey, size: 18),
                          ),
                        ),
                        if (correctAnswer == i)
                          Padding(padding: const EdgeInsets.only(right: 8),
                            child: Icon(Icons.check_circle_rounded, color: colors[i], size: 20)),
                      ]),
                      // Option image preview
                      if (optImg != null) Stack(children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                          child: Image.memory(optImg, height: 100, width: double.infinity, fit: BoxFit.contain)),
                        Positioned(top: 4, right: 4,
                          child: GestureDetector(
                            onTap: () => setS(() => optionImageBytes[i] = null),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                              child: const Icon(Icons.close, color: Colors.white, size: 12)))),
                      ]),
                    ]),
                  );
                }),
                const SizedBox(height: 16),

                // Save button
                SizedBox(width: double.infinity, height: 50,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save_rounded, color: Colors.white),
                    label: Text(existing != null ? 'نوێکردنەوە' : 'زیادکردن',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    onPressed: () {
                      if (questionController.text.trim().isEmpty) return;
                      final options = optionControllers.map((c) => c.text.trim()).toList();

                      // Close dialog immediately
                      Navigator.pop(ctx);

                      // Save in background
                      Future(() async {
                        String? imgBase64;
                        if (questionImageBytes != null) imgBase64 = base64Encode(questionImageBytes!);
                        final optImgBase64 = optionImageBytes.map((b) => b != null ? base64Encode(b) : '').toList();
                        final data = {
                          'question': questionController.text.trim(),
                          'options': options,
                          'correctAnswer': correctAnswer,
                          'questionImage': imgBase64 ?? '',
                          'optionImages': optImgBase64,
                            'order': existing?['order'] ?? DateTime.now().millisecondsSinceEpoch,
                        };
                        final ref = FirebaseFirestore.instance
                          .collection('courses').doc(widget.courseId)
                          .collection('lessons').doc(widget.lessonId)
                          .collection('quiz');
                        if (docId != null) await ref.doc(docId).update(data);
                        else await ref.add(data);
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0061AF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0),
                  )),
                const SizedBox(height: 8),
              ]),
            ),
          ),
        ),
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000D6B),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('بەڕێوەبردنی پرسیارەکان', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          Text(widget.lessonTitle, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
        ]),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.add_circle_rounded, color: Colors.white),
            label: const Text('زیادکردن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: _showAddQuestionDialog,
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
          .collection('courses').doc(widget.courseId)
          .collection('lessons').doc(widget.lessonId)
          .collection('quiz').orderBy('order').snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.quiz_rounded, size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              Text('هیچ پرسیارێک نییە', style: TextStyle(color: Colors.grey.shade400, fontSize: 16)),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: const Text('زیادکردنی پرسیار', style: TextStyle(color: Colors.white)),
                onPressed: _showAddQuestionDialog,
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
              final options = List<String>.from(data['options'] ?? []);
              final correct = data['correctAnswer'] ?? 0;
              final isMath = data['isMathMode'] ?? false;
              final hasImg = (data['questionImage'] ?? '').isNotEmpty;
              final optImgs = List<dynamic>.from(data['optionImages'] ?? []);
              final labels = ['A', 'B', 'C', 'D'];
              final colors = [Colors.blue, Colors.green, Colors.orange, Colors.red];

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Question header
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0061AF).withOpacity(0.04),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
                    child: Row(children: [
                      Container(
                        width: 28, height: 28,
                        decoration: BoxDecoration(color: const Color(0xFF0061AF), borderRadius: BorderRadius.circular(8)),
                        child: Center(child: Text((i + 1).toString(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)))),
                      const SizedBox(width: 10),
                      Expanded(child: Text(data['question'] ?? '',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                    ]),
                  ),

                  // Image
                  if (hasImg)
                    ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: Image.memory(
                        base64Decode(data['questionImage']),
                        height: 120, width: double.infinity, fit: BoxFit.contain)),

                  // Options
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(children: List.generate(options.length > 4 ? 4 : options.length, (j) {
                      final isCorrect = j == correct;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: isCorrect ? colors[j].withOpacity(0.08) : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isCorrect ? colors[j] : Colors.grey.shade200)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(
                              width: 22, height: 22,
                              decoration: BoxDecoration(
                                color: isCorrect ? colors[j] : Colors.grey.shade200,
                                shape: BoxShape.circle),
                              child: Center(child: Text(labels[j],
                                style: TextStyle(color: isCorrect ? Colors.white : Colors.grey.shade600,
                                  fontWeight: FontWeight.bold, fontSize: 11)))),
                            const SizedBox(width: 8),
                            Expanded(child: Text(options[j], style: TextStyle(
                              fontSize: 13, fontWeight: isCorrect ? FontWeight.bold : FontWeight.normal,
                              color: isCorrect ? colors[j] : Colors.black87))),
                            if (isCorrect) Icon(Icons.check_circle_rounded, color: colors[j], size: 16),
                          ]),
                          if (optImgs.isNotEmpty && j < optImgs.length && (optImgs[j] as String).isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6, left: 30),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.memory(base64Decode(optImgs[j] as String),
                                  height: 70, fit: BoxFit.contain))),
                        ]));
                    }))),

                  // Actions
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Row(children: [
                      Expanded(child: OutlinedButton.icon(
                        icon: const Icon(Icons.edit_rounded, size: 14),
                        label: const Text('دەستکاری', style: TextStyle(fontSize: 12)),
                        onPressed: () => _showAddQuestionDialog(existing: data, docId: doc.id),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0061AF),
                          side: const BorderSide(color: Color(0xFF0061AF)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 8)),
                      )),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.delete_outline_rounded, size: 14),
                        label: const Text('سڕینەوە', style: TextStyle(fontSize: 12)),
                        onPressed: () async => await doc.reference.delete(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12)),
                      ),
                    ])),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
