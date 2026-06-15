import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/widgets/video_player_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/upload_service.dart';
import 'add_lesson_screen.dart';

class ManageCourseScreen extends StatelessWidget {
  final String courseId;
  const ManageCourseScreen({super.key, required this.courseId});

  void _showEditCourseDialog(
      BuildContext context, Map<String, dynamic> data) {
    final titleKuCtrl =
        TextEditingController(text: data['title_ku'] ?? '');
    final titleEnCtrl =
        TextEditingController(text: data['title_en'] ?? '');
    final titleArCtrl =
        TextEditingController(text: data['title_ar'] ?? '');
    final descKuCtrl =
        TextEditingController(text: data['description_ku'] ?? '');
    final descEnCtrl =
        TextEditingController(text: data['description_en'] ?? '');
    final descArCtrl =
        TextEditingController(text: data['description_ar'] ?? '');
    final priceCtrl =
        TextEditingController(text: '${data['price'] ?? 0}');
    Uint8List? newImageBytes;
    String? newImageName;
    Uint8List? headerImageBytes;
    String? headerImageName;
    String uploadedHeaderUrl = data['headerImage'] ?? '';
    bool isUploading = false;
    bool isUploadingVideo = false;
    String uploadedVideoUrl = data['previewVideo'] ?? '';
    String headerType = data['headerType'] ?? 'image';
    final videoUrlCtrl = TextEditingController(text: data['previewVideo'] ?? '');
    int selectedColor = data['courseColor'] ?? 0xFF0080C2;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.95,
          builder: (_, ctrl) => SingleChildScrollView(
            controller: ctrl,
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom:
                  MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('دەستکاریکردنی کۆرس',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),

                // Thumbnail
                GestureDetector(
                  onTap: () async {
                    final picker = ImagePicker();
                    final picked = await picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1280,
                      imageQuality: 85,
                    );
                    if (picked != null) {
                      final bytes = await picked.readAsBytes();
                      setS(() {
                        newImageBytes = bytes;
                        newImageName = picked.name;
                      });
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    height: 140,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey.shade200,
                      image: newImageBytes != null
                          ? DecorationImage(
                              image: MemoryImage(newImageBytes!),
                              fit: BoxFit.cover)
                          : (data['thumbnail'] != null &&
                                  data['thumbnail'].isNotEmpty)
                              ? DecorationImage(
                                  image: NetworkImage(
                                      data['thumbnail']),
                                  fit: BoxFit.cover)
                              : null,
                    ),
                    child: newImageBytes == null &&
                            (data['thumbnail'] == null ||
                                data['thumbnail'].isEmpty)
                        ? Column(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate,
                                  size: 40,
                                  color: Colors.grey.shade400),
                              const SizedBox(height: 8),
                              Text('زیادکردنی وێنە',
                                  style: TextStyle(
                                      color: Colors.grey.shade500)),
                            ],
                          )
                        : Stack(
                            children: [
                              Positioned.fill(child: Container()),
                              Align(
                                alignment: Alignment.bottomRight,
                                child: Container(
                                  margin: const EdgeInsets.all(8),
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.edit,
                                      color: Colors.white, size: 16),
                                ),
                              ),
                              // Delete image button
                              Align(
                                alignment: Alignment.topRight,
                                child: GestureDetector(
                                  onTap: () => setS(() {
                                    newImageBytes = null;
                                    newImageName = null;
                                    data['thumbnail'] = '';
                                  }),
                                  child: Container(
                                    margin: const EdgeInsets.all(8),
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.delete,
                                        color: Colors.white, size: 16),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                // Header background image
                const Text('وێنەی پاشبنه‌مای هێدەر',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final picker = ImagePicker();
                    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
                    if (picked == null) return;
                    final bytes = await picked.readAsBytes();
                    setS(() {
                      headerImageBytes = bytes;
                      headerImageName = picked.name;
                    });
                  },
                  child: Container(
                    height: 130,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary.withOpacity(0.3), width: 2),
                      color: Colors.grey.shade50,
                      image: headerImageBytes != null
                          ? DecorationImage(image: MemoryImage(headerImageBytes!), fit: BoxFit.cover)
                          : uploadedHeaderUrl.isNotEmpty
                              ? DecorationImage(image: NetworkImage(uploadedHeaderUrl), fit: BoxFit.cover)
                              : null,
                    ),
                    child: (headerImageBytes == null && uploadedHeaderUrl.isEmpty)
                        ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(Icons.add_photo_alternate_rounded, size: 36, color: AppColors.primary.withOpacity(0.5)),
                            const SizedBox(height: 6),
                            Text('وێنەی پاشبنه‌ما هەڵبژێرە',
                              style: TextStyle(color: AppColors.primary.withOpacity(0.7), fontSize: 12)),
                          ])
                        : Align(
                            alignment: Alignment.topRight,
                            child: GestureDetector(
                              onTap: () => setS(() { headerImageBytes = null; uploadedHeaderUrl = ''; }),
                              child: Container(
                                margin: const EdgeInsets.all(6),
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                                child: const Icon(Icons.close, color: Colors.white, size: 14),
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),



                // Kurdish
                _sectionTitle('کوردی 🇮🇶'),
                _field(titleKuCtrl, 'ناونیشان *', Icons.title),
                const SizedBox(height: 8),
                _field(descKuCtrl, 'وەسف', Icons.description,
                    maxLines: 3),
                const SizedBox(height: 12),

                // English
                _sectionTitle('English 🌐'),
                _field(titleEnCtrl, 'Title', Icons.title),
                const SizedBox(height: 8),
                _field(descEnCtrl, 'Description',
                    Icons.description,
                    maxLines: 3),
                const SizedBox(height: 12),

                // Arabic
                _sectionTitle('العربية 🌍'),
                _fieldRTL(titleArCtrl, 'العنوان', Icons.title),
                const SizedBox(height: 8),
                _fieldRTL(
                    descArCtrl, 'الوصف', Icons.description,
                    maxLines: 3),
                const SizedBox(height: 12),

                // Price
                _field(priceCtrl, 'نرخ (\$)',
                    Icons.attach_money,
                    keyboardType: TextInputType.number),
                const SizedBox(height: 16),

                // Color picker
                const Text('ڕەنگی کارتی کۆرس',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                StatefulBuilder(
                  builder: (ctx2, setColor) {
                    final hexCtrl = TextEditingController(
                      text: selectedColor.toRadixString(16).substring(2).toUpperCase(),
                    );
                    final colors = [
                      0xFF0080C2, 0xFF1565C0, 0xFF0D47A1, 0xFF1976D2, 0xFF2196F3, 0xFF03A9F4, 0xFF00BCD4,
                      0xFF4CAF50, 0xFF2E7D32, 0xFF388E3C, 0xFF00796B, 0xFF009688, 0xFF43A047,
                      0xFFF44336, 0xFFE53935, 0xFFD32F2F, 0xFFE91E63, 0xFFC2185B, 0xFFAD1457,
                      0xFF9C27B0, 0xFF7B1FA2, 0xFF6A1B9A, 0xFF673AB7, 0xFF512DA8, 0xFF3F51B5,
                      0xFFFF9800, 0xFFF57C00, 0xFFFF5722, 0xFFE64A19, 0xFFFFC107, 0xFFFFB300,
                      0xFF795548, 0xFF5D4037, 0xFF607D8B, 0xFF455A64, 0xFF37474F, 0xFF212121,
                      0xFF000074, 0xFF000D6B, 0xFF880E4F, 0xFF004D40, 0xFF1A237E, 0xFF311B92,
                    ];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity, height: 50,
                          decoration: BoxDecoration(
                            color: Color(selectedColor),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              '#' + selectedColor.toRadixString(16).substring(2).toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8, runSpacing: 8,
                          children: colors.map((colorValue) {
                            final isSelected = selectedColor == colorValue;
                            return GestureDetector(
                              onTap: () {
                                setColor(() => selectedColor = colorValue);
                                setS(() => selectedColor = colorValue);
                              },
                              child: Container(
                                width: 32, height: 32,
                                decoration: BoxDecoration(
                                  color: Color(colorValue),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isSelected ? Colors.white : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              width: 38, height: 38,
                              decoration: BoxDecoration(
                                color: Color(selectedColor),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: hexCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Hex',
                                  prefixText: '#',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                onChanged: (val) {
                                  if (val.length == 6) {
                                    try {
                                      final color = int.parse('FF' + val, radix: 16);
                                      setColor(() => selectedColor = color);
                                      setS(() => selectedColor = color);
                                    } catch (_) {}
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Save button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: isUploading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2))
                        : const Icon(Icons.save),
                    label: Text(
                      isUploading
                          ? 'پاشەکەوتدەکرێت...'
                          : 'پاشەکەوتکردن',
                      style: const TextStyle(fontSize: 16),
                    ),
                    onPressed: isUploading
                        ? null
                        : () async {
                            setS(() => isUploading = true);
                            try {
                              // Upload new image if selected
                              String thumbnailUrl =
                                  data['thumbnail'] ?? '';
                              if (newImageBytes != null) {
                                final uploaded =
                                    await UploadService
                                        .uploadImage(
                                  imageBytes: newImageBytes!,
                                  fileName: newImageName ??
                                      'thumbnail.jpg',
                                );
                                if (uploaded != null) {
                                  thumbnailUrl = uploaded;
                                }
                              }


                              // Use empty string if thumbnail was deleted
                              if (thumbnailUrl.isEmpty && newImageBytes == null) {
                                thumbnailUrl = data['thumbnail'] ?? '';
                              }

                              // Upload header background image
                              String headerImageUrl = uploadedHeaderUrl;
                              if (headerImageBytes != null) {
                                final uploaded = await UploadService.uploadImage(
                                  imageBytes: headerImageBytes!,
                                  fileName: headerImageName ?? 'header_bg.jpg',
                                );
                                if (uploaded != null) headerImageUrl = uploaded;
                              }

                              await FirebaseFirestore.instance
                                  .collection('courses')
                                  .doc(courseId)
                                  .update({
                                'title_ku':
                                    titleKuCtrl.text.trim(),
                                'title_en':
                                    titleEnCtrl.text.trim(),
                                'title_ar':
                                    titleArCtrl.text.trim(),
                                'description_ku':
                                    descKuCtrl.text.trim(),
                                'description_en':
                                    descEnCtrl.text.trim(),
                                'description_ar':
                                    descArCtrl.text.trim(),
                                'price':
                                    double.tryParse(
                                            priceCtrl.text) ??
                                        0,
                                'thumbnail': thumbnailUrl,
                                'headerImage': headerImageUrl,
                                'headerType': headerType,
                                'courseColor': selectedColor,
                              });

                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        '✅ کۆرس نوێکرایەوە!'),
                                    backgroundColor:
                                        AppColors.success,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  SnackBar(
                                      content:
                                          Text('هەڵە: \$e')),
                                );
                              }
                            } finally {
                              setS(() => isUploading = false);
                            }
                          },
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title,
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 14)),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _fieldRTL(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      textDirection: TextDirection.rtl,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(locale.tr('manage_course')),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Add Group/Chapter button

          // Add Lesson directly button
          FloatingActionButton.extended(
            heroTag: 'lesson',
            backgroundColor: const Color(0xFF0061AF),
            foregroundColor: Colors.white,
            icon: const Icon(Icons.play_circle_fill_rounded),
            label: Text(locale.isKurdish ? 'زیادکردنی وانە' : locale.isArabic ? 'إضافة درس' : 'Add Lesson'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddLessonScreen(courseId: courseId),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('courses')
            .doc(courseId)
            .snapshots(),
        builder: (context, courseSnap) {
          if (courseSnap.connectionState ==
              ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator());
          }
          final courseData = courseSnap.data?.data()
                  as Map<String, dynamic>? ??
              {};
          final title = locale.isKurdish
              ? courseData['title_ku'] ??
                  courseData['title_en'] ??
                  ''
              : locale.isArabic
                  ? courseData['title_ar'] ??
                      courseData['title_en'] ??
                      ''
                  : courseData['title_en'] ?? '';

          return Column(
            children: [
              // Course header with edit
              Container(
                padding: const EdgeInsets.all(16),
                color: AppColors.primary.withOpacity(0.05),
                child: Row(
                  children: [
                    // Thumbnail
                    if (courseData['thumbnail'] != null &&
                        courseData['thumbnail'].isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          courseData['thumbnail'],
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const SizedBox(),
                        ),
                      ),
                    if (courseData['thumbnail'] != null &&
                        courseData['thumbnail'].isNotEmpty)
                      const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(
                            locale.isKurdish ? '${courseData['price'] ?? 0} دیناری عێراقی' : locale.isArabic ? '${courseData['price'] ?? 0} دینار العراقي' : '${courseData['price'] ?? 0} IQD',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 90,
                      child: ElevatedButton.icon(
                        icon:
                            const Icon(Icons.edit, size: 16),
                        label: Text(locale.tr('edit')),
                        onPressed: () =>
                            _showEditCourseDialog(
                                context, courseData),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Lessons list
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('courses')
                      .doc(courseId)
                      .collection('lessons')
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
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(Icons.video_library_outlined,
                                size: 64,
                                color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            Text(locale.tr('no_lessons')),
                            const SizedBox(height: 8),
                            Text(
                              locale.tr('click_add_lesson'),
                              style: const TextStyle(
                                  color: Colors.grey),
                            ),
                          ],
                        ),
                      );
                    }

                    // All lessons - no chapters
                    final allDocs = snapshot.data!.docs..sort((a, b) {
                      final aO = ((a.data() as Map)['order'] ?? 0) as int;
                      final bO = ((b.data() as Map)['order'] ?? 0) as int;
                      return aO.compareTo(bO);
                    });

                    return ReorderableListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: allDocs.length,
                      onReorder: (oldIdx, newIdx) async {
                        if (newIdx > oldIdx) newIdx--;
                        final reordered = List<QueryDocumentSnapshot>.from(allDocs);
                        final item = reordered.removeAt(oldIdx);
                        reordered.insert(newIdx, item);
                        final batch = FirebaseFirestore.instance.batch();
                        for (int i = 0; i < reordered.length; i++) {
                          batch.update(reordered[i].reference, {'order': i + 1});
                        }
                        await batch.commit();
                      },
                      itemBuilder: (context, idx) {
                        final doc = allDocs[idx];
                        final data = doc.data() as Map<String, dynamic>;
                        final title = locale.isKurdish
                            ? data['title_ku'] ?? data['title_en'] ?? ''
                            : locale.isArabic
                                ? data['title_ar'] ?? data['title_en'] ?? ''
                                : data['title_en'] ?? '';
                        return _lessonCard(context, locale, doc, data, title, idx, courseId, key: ValueKey(doc.id));
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _lessonCard(BuildContext context, locale, QueryDocumentSnapshot doc, Map<String, dynamic> data, String title, int index, String courseId, {required Key key}) {
    return Card(
      key: key,
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: Colors.grey.shade100)),
      child: ListTile(
        dense: true,
        leading: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.drag_handle_rounded, color: Colors.grey, size: 18),
          const SizedBox(width: 4),
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.primary,
            child: Text((index + 1).toString(), style: const TextStyle(color: Colors.white, fontSize: 11)),
          ),
        ]),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
        subtitle: Text((data['duration'] ?? 0).toString() + ' min', style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            icon: const Icon(Icons.quiz_rounded, color: Colors.orange, size: 18),
            tooltip: locale.tr('quiz'),
            onPressed: () => context.push(
              '/manage-quiz/$courseId/${doc.id}',
              extra: {'lessonTitle': title},
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Color(0xFF0061AF), size: 18),
            onPressed: () => showModalBottomSheet(
              context: context, isScrollControlled: true,
              builder: (_) => AddLessonScreen(courseId: courseId, lessonId: doc.id, existingData: data),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
            onPressed: () async {
              await doc.reference.delete();
              await FirebaseFirestore.instance.collection('courses').doc(courseId)
                  .update({'totalLessons': FieldValue.increment(-1)});
            },
          ),
        ]),
      ),
    );
  }
}