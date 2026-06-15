import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:reorderables/reorderables.dart';

class ReorderLessonsScreen extends StatefulWidget {
  final String courseId;
  const ReorderLessonsScreen({super.key, required this.courseId});
  @override
  State<ReorderLessonsScreen> createState() => _ReorderLessonsScreenState();
}

class _ReorderLessonsScreenState extends State<ReorderLessonsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final chaptersSnap = await FirebaseFirestore.instance
        .collection('courses').doc(widget.courseId)
        .collection('chapters').orderBy('order').get();
    final lessonsSnap = await FirebaseFirestore.instance
        .collection('courses').doc(widget.courseId)
        .collection('lessons').orderBy('order').get();

    final List<Map<String, dynamic>> items = [];

    // Direct lessons
    for (final l in lessonsSnap.docs) {
      final d = l.data();
      if ((d['chapterId'] ?? '') == '') {
        items.add({'type': 'lesson', 'id': l.id, 'data': d, 'chapterId': ''});
      }
    }

    // Chapters + lessons
    for (final ch in chaptersSnap.docs) {
      final chData = ch.data();
      items.add({'type': 'chapter', 'id': ch.id, 'data': chData});
      for (final l in lessonsSnap.docs) {
        final d = l.data();
        if (d['chapterId'] == ch.id) {
          items.add({'type': 'lesson', 'id': l.id, 'data': d, 'chapterId': ch.id});
        }
      }
    }

    setState(() { _items = items; _loading = false; });
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      final item = _items[oldIndex];

      if (item['type'] == 'chapter') {
        // Collect chapter block (header + all its lessons)
        final chId = item['id'] as String;
        final block = <Map<String, dynamic>>[];
        block.add(_items[oldIndex]);
        int i = oldIndex + 1;
        while (i < _items.length &&
            _items[i]['type'] == 'lesson' &&
            _items[i]['chapterId'] == chId) {
          block.add(_items[i]);
          i++;
        }

        // Remove the block
        _items.removeRange(oldIndex, oldIndex + block.length);

        // Calculate insert position
        int insertAt = newIndex;
        if (insertAt > oldIndex) insertAt = insertAt - block.length + 1;
        if (insertAt < 0) insertAt = 0;
        if (insertAt > _items.length) insertAt = _items.length;

        // If inserting in middle of another chapter's lessons, move to before that chapter
        if (insertAt > 0 && insertAt < _items.length &&
            _items[insertAt]['type'] == 'lesson') {
          // Find the chapter that owns this lesson
          int ci = insertAt - 1;
          while (ci >= 0 && _items[ci]['type'] != 'chapter') ci--;
          if (ci >= 0) insertAt = ci;
        }

        _items.insertAll(insertAt, block);
      } else {
        // Move single lesson
        final lesson = _items.removeAt(oldIndex);
        int insertAt = newIndex;
        if (insertAt > oldIndex) insertAt--;
        if (insertAt < 0) insertAt = 0;
        if (insertAt > _items.length) insertAt = _items.length;

        // Don't allow moving before a chapter header that owns it
        _items.insert(insertAt, lesson);

        // Update chapterId
        String newChapterId = '';
        for (int j = insertAt - 1; j >= 0; j--) {
          if (_items[j]['type'] == 'chapter') {
            newChapterId = _items[j]['id'] as String;
            break;
          }
        }
        _items[insertAt] = {...lesson, 'chapterId': newChapterId};
      }
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final batch = FirebaseFirestore.instance.batch();
      final courseRef = FirebaseFirestore.instance
          .collection('courses').doc(widget.courseId);
      int chapterOrder = 1;
      int lessonOrder = 1;

      for (final item in _items) {
        if (item['type'] == 'chapter') {
          lessonOrder = 1;
          batch.update(courseRef.collection('chapters').doc(item['id']),
              {'order': chapterOrder++});
        } else {
          batch.update(courseRef.collection('lessons').doc(item['id']),
              {'order': lessonOrder++, 'chapterId': item['chapterId']});
        }
      }

      await batch.commit();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('✅ پاشەکەوتکرا!'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('هەڵە: ' + e.toString()), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000D6B),
        title: const Text('ڕیزبەندی وانە و گرووپ',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
          else
            TextButton.icon(
              icon: const Icon(Icons.save_rounded, color: Colors.white),
              label: const Text('پاشەکەوتکردن',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: _save,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: const Color(0xFF0061AF).withOpacity(0.08),
                child: const Row(children: [
                  Icon(Icons.drag_indicator_rounded, color: Color(0xFF0061AF), size: 16),
                  SizedBox(width: 8),
                  Expanded(child: Text(
                    'گرووپ بکێشە بۆ گۆڕینی شوێن — وانەکانی ناوەوەش لەگەڵ دەچن',
                    style: TextStyle(fontSize: 12, color: Color(0xFF0061AF)),
                  )),
                ]),
              ),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    ReorderableSliverList(
                      onReorder: _onReorder,
                      delegate: ReorderableSliverChildListDelegate(
                        _items.asMap().entries.map((entry) {
                          final item = entry.value;
                          final data = item['data'] as Map<String, dynamic>;

                          if (item['type'] == 'chapter') {
                            final name = data['name_ku'] ?? data['name_en'] ?? '';
                            final count = _items.where((i) =>
                                i['type'] == 'lesson' && i['chapterId'] == item['id']).length;
                            return Container(
                              key: ValueKey('ch_${item['id']}'),
                              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0061AF),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [BoxShadow(
                                    color: const Color(0xFF0061AF).withOpacity(0.4),
                                    blurRadius: 8, offset: const Offset(0, 3))],
                              ),
                              child: ListTile(
                                leading: const Icon(Icons.drag_indicator_rounded,
                                    color: Colors.white70, size: 24),
                                title: Text(name,
                                    style: const TextStyle(
                                        color: Colors.white, fontWeight: FontWeight.bold)),
                                subtitle: Text(count.toString() + ' وانە',
                                    style: TextStyle(
                                        color: Colors.white.withOpacity(0.7), fontSize: 11)),
                                trailing: const Icon(Icons.folder_rounded,
                                    color: Colors.white70, size: 20),
                              ),
                            );
                          } else {
                            final title = data['title_ku'] ?? data['title_en'] ?? '';
                            final isInChapter = (item['chapterId'] as String) != '';
                            return Container(
                              key: ValueKey('ls_${item['id']}'),
                              margin: EdgeInsets.fromLTRB(
                                  isInChapter ? 28 : 16, 0, 16, 3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isInChapter
                                      ? const Color(0xFF0061AF).withOpacity(0.15)
                                      : Colors.grey.shade200,
                                ),
                              ),
                              child: ListTile(
                                dense: true,
                                leading: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(Icons.drag_indicator_rounded,
                                      color: Colors.grey.shade400, size: 20),
                                  const SizedBox(width: 4),
                                  CircleAvatar(
                                    radius: 11,
                                    backgroundColor: isInChapter
                                        ? const Color(0xFF0061AF).withOpacity(0.1)
                                        : Colors.grey.shade100,
                                    child: Icon(Icons.play_arrow_rounded,
                                        color: isInChapter
                                            ? const Color(0xFF0061AF)
                                            : Colors.grey,
                                        size: 13),
                                  ),
                                ]),
                                title: Text(title,
                                    style: const TextStyle(
                                        fontSize: 12, fontWeight: FontWeight.w500)),
                                subtitle: Text(
                                    (data['duration'] ?? 0).toString() + ' min',
                                    style: TextStyle(
                                        fontSize: 10, color: Colors.grey.shade400)),
                              ),
                            );
                          }
                        }).toList(),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
              ),
            ]),
    );
  }
}
