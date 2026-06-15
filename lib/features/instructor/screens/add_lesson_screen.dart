import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'dart:io' as dart_io;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/upload_service.dart';

class AddLessonScreen extends StatefulWidget {
  final String courseId;
  final String? lessonId;
  final Map<String, dynamic>? existingData;
  const AddLessonScreen({
    super.key,
    required this.courseId,
    this.lessonId,
    this.existingData,
  });
  @override
  State<AddLessonScreen> createState() => _AddLessonScreenState();
}

class _AddLessonScreenState extends State<AddLessonScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleKuController;
  late final TextEditingController _titleEnController;
  late final TextEditingController _titleArController;
  late final TextEditingController _durationController;
  late final TextEditingController _descController;

  bool _isFree = false;
  bool _isLoading = false;
  bool _isUploading = false;
  double _uploadProgress = 0;
  String _uploadStatus = '';

  // Video state
  String? _existingVideoUrl;   // already uploaded URL
  Uint8List? _videoBytes;      // web picked bytes
  String? _videoPath;          // mobile picked path
  String? _videoName;          // file name for display

  // Chapter state

  void _initFromData(Map<String, dynamic>? d) {
    _titleKuController.text = d?['title_ku'] ?? '';
    _titleEnController.text = d?['title_en'] ?? '';
    _titleArController.text = d?['title_ar'] ?? '';
    _durationController.text = (d?['duration'] ?? 0).toString();
    _descController.text = d?['description'] ?? '';
    _isFree = d?['isFree'] ?? false;
    final videoUrl = d?['videoUrl'] as String? ?? '';
    _existingVideoUrl = videoUrl.isNotEmpty ? videoUrl : null;
    _videoBytes = null;
    _videoPath = null;
    _videoName = _existingVideoUrl != null ? _existingVideoUrl!.split('/').last : null;
  }

  @override
  void initState() {
    super.initState();
    _titleKuController = TextEditingController();
    _titleEnController = TextEditingController();
    _titleArController = TextEditingController();
    _durationController = TextEditingController();
    _descController = TextEditingController();
    _initFromData(widget.existingData);
    // Always fetch fresh data from Firestore when editing
    if (widget.lessonId != null) _loadFreshData();
  }

  Future<void> _loadFreshData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('courses').doc(widget.courseId)
          .collection('lessons').doc(widget.lessonId)
          .get();
      if (doc.exists && mounted) {
        setState(() => _initFromData(doc.data()));
      }
    } catch (e) {
      debugPrint('loadFreshData error: \$e');
    }
  }

  @override
  void didUpdateWidget(AddLessonScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lessonId != widget.lessonId) {
      setState(() => _initFromData(widget.existingData));
    }
  }

  @override
  void dispose() {
    _titleKuController.dispose();
    _titleEnController.dispose();
    _titleArController.dispose();
    _durationController.dispose();
    _descController.dispose();
    super.dispose();
  }

  bool get _hasVideo => _existingVideoUrl != null || _videoBytes != null || _videoPath != null;

  Future<void> _pickVideo() async {
    // Show picking indicator immediately and clear old video
    setState(() { 
      _isUploading = true; 
      _uploadProgress = 0; 
      _uploadStatus = 'هەڵبژاردن...';
      _existingVideoUrl = null;
      _videoBytes = null;
      _videoPath = null;
      _videoName = null;
    });
    try {
      if (kIsWeb) {
        final result = await FilePicker.platform.pickFiles(type: FileType.video, withData: true);
        if (result == null || result.files.isEmpty) {
          setState(() { _isUploading = false; _uploadStatus = ''; });
          return;
        }
        final file = result.files.first;
        if (file.bytes == null) {
          setState(() { _isUploading = false; _uploadStatus = ''; });
          return;
        }
        setState(() {
          _videoBytes = file.bytes;
          _videoPath = null;
          _videoName = file.name;
          _existingVideoUrl = null;
          _uploadStatus = 'ئامادەکاری...';
        });
      } else {
        final result = await FilePicker.platform.pickFiles(type: FileType.video, withData: false);
        if (result == null || result.files.isEmpty) {
          setState(() { _isUploading = false; _uploadStatus = ''; });
          return;
        }
        final file = result.files.first;
        if (file.path == null) {
          setState(() { _isUploading = false; _uploadStatus = ''; });
          return;
        }
        setState(() {
          _videoPath = file.path;
          _videoBytes = null;
          _videoName = file.name;
          _existingVideoUrl = null;
          _uploadStatus = 'ئامادەکاری...';
        });
      }
      // Start upload immediately
      _startUploadInBackground();
    } catch (e) {
      setState(() { _isUploading = false; _uploadStatus = ''; });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('هەڵە: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _startUploadInBackground() async {
    final url = await _uploadVideo();
    if (url != null) {
      setState(() {
        _existingVideoUrl = url;
        _videoBytes = null;
        _videoPath = null;
      });
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ بارکردنی ڤیدیۆ سەرکەوتوو نەبوو'), backgroundColor: Colors.red));
    }
  }

  void _clearVideo() => setState(() {
    _existingVideoUrl = null;
    _videoBytes = null;
    _videoPath = null;
    _videoName = null;
  });

  Future<String?> _uploadVideo() async {
    if (!_isUploading) setState(() { _isUploading = true; _uploadProgress = 0; _uploadStatus = 'ئامادەکاری...'; });

    void onProgress(double p) {
      if (mounted) setState(() {
        _uploadProgress = p;
        _uploadStatus = '${(p * 100).toInt()}% باردەکرێت...';
      });
    }

    String? url;
    try {
      if (_videoPath != null) {
        onProgress(0.01);
        url = await UploadService.uploadVideoFromPath(
          filePath: _videoPath!,
          fileName: _videoName ?? 'video.mp4',
          onProgress: onProgress,
        );
      } else if (_videoBytes != null) {
        onProgress(0.01);
        url = await UploadService.uploadVideo(
          videoBytes: _videoBytes!,
          fileName: _videoName ?? 'video.mp4',
          onProgress: onProgress,
        );
      }
    } catch (e) {
      debugPrint('Upload error: $e');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('هەڵەی بارکردن: $e'), backgroundColor: Colors.red));
    }

    if (mounted) setState(() { _isUploading = false; _uploadStatus = ''; });
    return url;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_hasVideo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تکایە ڤیدیۆیەک هەڵبژێرە'), backgroundColor: Colors.orange));
      return;
    }
    setState(() { _isLoading = true; _uploadProgress = 0; });
    


    try {
      String videoUrl = _existingVideoUrl ?? '';

      // Upload if new video selected
      if (_videoBytes != null || _videoPath != null) {
        final uploaded = await _uploadVideo();
        if (uploaded == null) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ بارکردن سەرکەوتوو نەبوو، دووبارە هەوڵ بدەرەوە'),
              backgroundColor: Colors.red));
          setState(() => _isLoading = false);
          return;
        }
        videoUrl = uploaded;
      }

      final lessonsRef = FirebaseFirestore.instance
          .collection('courses').doc(widget.courseId).collection('lessons');
      final existing = await lessonsRef.get();
      final nextOrder = widget.existingData != null
          ? (widget.existingData!['order'] ?? existing.docs.length)
          : existing.docs.length + 1;

      final lessonData = <String, dynamic>{
        'title_ku': _titleKuController.text.trim(),
        'title_en': _titleEnController.text.trim(),
        'title_ar': _titleArController.text.trim(),
        'videoUrl': videoUrl,
        'duration': int.tryParse(_durationController.text) ?? 0,
        'description': _descController.text.trim(),
        'isFree': _isFree,
        'chapterId': '',
        'order': nextOrder,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (widget.lessonId != null) {
        await lessonsRef.doc(widget.lessonId).update(lessonData);
      } else {
        lessonData['createdAt'] = FieldValue.serverTimestamp();
        await lessonsRef.add(lessonData);
        await FirebaseFirestore.instance.collection('courses')
            .doc(widget.courseId).update({'totalLessons': FieldValue.increment(1)});
      }

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ وانەکە پاشەکەوتکرا!'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('هەڵە: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000D6B),
        title: Text(widget.lessonId != null ? 'دەستکاریکردنی وانە' : 'زیادکردنی وانەی نوێ',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [

            const SizedBox(height: 14),

            // Video upload
            _card(title: 'ڤیدیۆی وانە', icon: Icons.videocam_rounded,
              child: Column(children: [
                // Upload progress
                if (_isUploading) ...[
                  const SizedBox(height: 4),
                  Row(children: [
                    Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _uploadProgress > 0 ? _uploadProgress : null,
                        minHeight: 12,
                        backgroundColor: Colors.grey.shade200,
                        color: const Color(0xFF0061AF)))),
                    const SizedBox(width: 10),
                    Text(_uploadProgress > 0 ? '${(_uploadProgress * 100).toInt()}%' : '...',
                      style: const TextStyle(color: Color(0xFF0061AF), fontWeight: FontWeight.bold, fontSize: 13)),
                  ]),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const SizedBox(width: 12, height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0061AF))),
                    const SizedBox(width: 8),
                    Text(_uploadStatus.isNotEmpty ? _uploadStatus : 'ئامادەکاری...',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  ]),
                  const SizedBox(height: 10),
                ]
                // Existing URL
                else if (_existingVideoUrl != null) ...[
                  _videoStatus(icon: Icons.check_circle_rounded, color: Colors.green,
                    name: _existingVideoUrl!.split('/').last, info: 'بارکراوە'),
                  const SizedBox(height: 8),
                ]
                // Web bytes picked
                else if (_videoBytes != null) ...[
                  _videoStatus(icon: Icons.video_file_rounded, color: Colors.blue,
                    name: _videoName ?? 'video.mp4',
                    info: '${(_videoBytes!.length / (1024 * 1024)).toStringAsFixed(1)} MB'),
                  const SizedBox(height: 8),
                ]
                // Mobile path picked
                else if (_videoPath != null) ...[
                  _videoStatus(icon: Icons.video_file_rounded, color: Colors.blue,
                    name: _videoName ?? 'video.mp4', info: 'هەڵبژێردرا'),
                  const SizedBox(height: 8),
                ],

                SizedBox(width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: Icon(_hasVideo ? Icons.swap_horiz_rounded : Icons.upload_file_rounded),
                    label: Text(_hasVideo ? 'گۆڕینی ڤیدیۆ' : 'هەڵبژاردنی ڤیدیۆ'),
                    onPressed: _isUploading ? null : _pickVideo,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0061AF),
                      side: const BorderSide(color: Color(0xFF0061AF)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  )),
              ])),
            const SizedBox(height: 14),

            // Titles
            _card(title: 'ناونیشانی وانە', icon: Icons.title_rounded,
              child: Column(children: [
                TextFormField(controller: _titleKuController,
                  decoration: const InputDecoration(labelText: 'کوردی 🇮🇶',
                    prefixIcon: Icon(Icons.title), border: OutlineInputBorder(), isDense: true),
                  validator: (v) => v!.isEmpty ? 'پێویستە' : null),
                const SizedBox(height: 10),
                TextFormField(controller: _titleEnController, textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(labelText: 'English 🌐',
                    prefixIcon: Icon(Icons.title), border: OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 10),
                TextFormField(controller: _titleArController, textDirection: TextDirection.rtl,
                  decoration: const InputDecoration(labelText: 'العربية 🌍',
                    prefixIcon: Icon(Icons.title), border: OutlineInputBorder(), isDense: true)),
              ])),
            const SizedBox(height: 14),

            // Settings
            _card(title: 'ڕێکخستن', icon: Icons.settings_rounded,
              child: Column(children: [
                TextFormField(controller: _durationController, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'کاتی وانە (خولەک)',
                    prefixIcon: Icon(Icons.timer_rounded), suffixText: 'min',
                    border: OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 10),
                TextFormField(controller: _descController, maxLines: 2,
                  decoration: const InputDecoration(labelText: 'وەسف (ئارەزوومەندانە)',
                    prefixIcon: Icon(Icons.description_rounded),
                    border: OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: _isFree ? Colors.green.shade50 : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _isFree ? Colors.green.shade200 : Colors.grey.shade200)),
                  child: SwitchListTile(dense: true, value: _isFree,
                    onChanged: (v) => setState(() => _isFree = v),
                    title: Text('وانەی بەخۆرایی', style: TextStyle(fontWeight: FontWeight.w500,
                      fontSize: 13, color: _isFree ? Colors.green.shade700 : Colors.black87)),
                    subtitle: Text('بەکارهێنەران بەبێ تۆمارکردن دەیبینن',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                    activeColor: Colors.green,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12))),
              ])),
            const SizedBox(height: 20),

            // Save button
            SizedBox(width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: _isLoading || _isUploading ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0061AF),
                  disabledBackgroundColor: Colors.grey.shade300,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0),
                child: _isLoading
                  ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                      const SizedBox(width: 10),
                      Text(_isUploading ? _uploadStatus : 'پاشەکەوتدەکرێت...',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))])
                  : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.save_rounded, color: Colors.white), SizedBox(width: 8),
                      Text('پاشەکەوتکردن',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]))),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _videoStatus({required IconData icon, required Color color, required String name, required String info}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withOpacity(0.3))),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500),
            maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(info, style: TextStyle(fontSize: 10, color: color.withOpacity(0.7))),
        ])),
        GestureDetector(onTap: _clearVideo,
          child: const Icon(Icons.close_rounded, color: Colors.red, size: 18)),
      ]));
  }

  Widget _card({required String title, required IconData icon, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: const Color(0xFF0061AF), size: 18), const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF000D6B))),
        ]),
        const SizedBox(height: 12),
        child,
      ]));
  }

  Widget _selectTile({required bool selected, required IconData icon, required String label, required VoidCallback onTap}) {
    return GestureDetector(onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0061AF).withOpacity(0.08) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? const Color(0xFF0061AF) : Colors.grey.shade200,
            width: selected ? 1.5 : 1)),
        child: Row(children: [
          Icon(icon, color: selected ? const Color(0xFF0061AF) : Colors.grey, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: TextStyle(
            color: selected ? const Color(0xFF0061AF) : Colors.grey.shade700,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal, fontSize: 13))),
          if (selected) const Icon(Icons.check_circle_rounded, color: Color(0xFF0061AF), size: 18),
        ])));
  }
}
