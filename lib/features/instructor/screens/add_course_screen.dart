import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/upload_service.dart';
import '../../../core/widgets/video_player_widget.dart';

class AddCourseScreen extends StatefulWidget {
  const AddCourseScreen({super.key});
  @override
  State<AddCourseScreen> createState() => _AddCourseScreenState();
}

class _AddCourseScreenState extends State<AddCourseScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleKuController = TextEditingController();
  final _titleEnController = TextEditingController();
  final _titleArController = TextEditingController();
  final _descKuController = TextEditingController();
  final _descEnController = TextEditingController();
  final _descArController = TextEditingController();
  final _priceController = TextEditingController(text: '0');
  final _hoursController = TextEditingController(text: '0');
  final _videoUrlController = TextEditingController();

  String _selectedCategory = 'پڕۆگرامسازی';
  bool _isCustomCategory = false;
  final _customCategoryController = TextEditingController();
  final _customCategoryEnController = TextEditingController();
  final _customCategoryArController = TextEditingController();
  String _categoryType = 'general';
  String _selectedGeneralCategory = 'computer';
  String? _selectedSchoolClass;
  String? _selectedSchoolBranch;

  final Map<String, Map<String, String>> _generalCategories = {
    'computer':   {'ku': 'کۆمپیووتەر', 'ar': 'حاسوب',   'en': 'Computer'},
    'business':   {'ku': 'بازرگانی',   'ar': 'الأعمال', 'en': 'Business'},
    'languages':  {'ku': 'زمان',       'ar': 'اللغات',  'en': 'Languages'},
    'scientific': {'ku': 'زانستی',     'ar': 'علوم',    'en': 'Scientific'},
    'arts':       {'ku': 'هونەر',      'ar': 'فنون',    'en': 'Arts'},
    'music':      {'ku': 'موزیک',      'ar': 'موسيقى',  'en': 'Music'},
    'religion':   {'ku': 'ئەیین',      'ar': 'الدين',   'en': 'Religion'},
    'health':     {'ku': 'تەندروستی',  'ar': 'الصحة',   'en': 'Health'},
    'history':    {'ku': 'مێژوو',      'ar': 'التاريخ', 'en': 'History'},
    'sports':     {'ku': 'وەرزش',      'ar': 'الرياضة', 'en': 'Sports'},
  };

  String _buildCategoryValue() {
    if (_categoryType == 'general') return _selectedGeneralCategory;
    if (_selectedSchoolClass == null) return 'school';
    String val = 'class_' + (_selectedSchoolClass ?? '');
    if (_selectedSchoolBranch != null) val += '_' + _selectedSchoolBranch!;
    return val;
  }
  int _selectedColor = 0xFF0080C2;
  final _hexColorController = TextEditingController(text: '0080C2');
  String _selectedLevel = 'سەرەتایی';
  String _headerType = 'image'; // image or video
  bool _isLoading = false;
  bool _isUploadingImage = false;
  bool _isUploadingVideo = false;
  Uint8List? _thumbnailBytes;
  String? _thumbnailFileName;
  Uint8List? _headerImageBytes;
  String? _headerImageFileName;
  String _uploadedVideoUrl = '';

  final List<String> _categories = [
    'پڕۆگرامسازی', 'دیزاین', 'بازرگانی',
    'زمان', 'زانست', 'بیرکاری', 'هونەر',
    'موزیک', 'وێنەکێشان', 'تەندروستی',
  ];

  final List<String> _levels = [
    'سەرەتایی', 'ناوەڕاست', 'پێشکەوتوو'
  ];

  @override
  void dispose() {
    _titleKuController.dispose();
    _titleEnController.dispose();
    _titleArController.dispose();
    _descKuController.dispose();
    _descEnController.dispose();
    _descArController.dispose();
    _priceController.dispose();
    _hoursController.dispose();
    _videoUrlController.dispose();
    _hexColorController.dispose();
    _customCategoryController.dispose();
    _customCategoryEnController.dispose();
    _customCategoryArController.dispose();
    super.dispose();
  }

  Future<void> _pickThumbnail() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        maxHeight: 720,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _thumbnailBytes = bytes;
          _thumbnailFileName = picked.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('هەڵە: \$e')),
        );
      }
    }
  }

  Future<void> _pickHeaderImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (picked != null && mounted) {
        final bytes = await picked.readAsBytes();
        setState(() { _headerImageBytes = bytes; _headerImageFileName = picked.name; });
      }
    } catch (e) {}
  }

  Future<void> _pickAndUploadVideo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (file.bytes == null) return;

      setState(() => _isUploadingVideo = true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ڤیدیۆکە باردەکرێت... چاوەڕوانبە'),
          duration: Duration(seconds: 30),
        ),
      );

      final url = await UploadService.uploadVideo(
        videoBytes: file.bytes!,
        fileName: file.name,
      );

      if (url != null && mounted) {
        setState(() {
          _uploadedVideoUrl = url;
          _videoUrlController.text = url;
          _isUploadingVideo = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ ڤیدیۆ بارکرا!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingVideo = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('هەڵە: \$e')),
        );
      }
    }
  }

  Future<void> _saveCourse() async {
    if (_titleKuController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تکایە ناونیشانی کوردی بنووسە'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;

      // Upload thumbnail
      String thumbnailUrl = '';
      if (_thumbnailBytes != null) {
        setState(() => _isUploadingImage = true);
        final uploaded = await UploadService.uploadImage(
          imageBytes: _thumbnailBytes!,
          fileName: _thumbnailFileName ?? 'thumbnail.jpg',
        );
        if (uploaded != null) thumbnailUrl = uploaded;
        setState(() => _isUploadingImage = false);
      }

      // Upload header background image
      String headerImageUrl = '';
      if (_headerImageBytes != null) {
        final uploadedHeader = await UploadService.uploadImage(
          imageBytes: _headerImageBytes!,
          fileName: _headerImageFileName ?? 'header_bg.jpg',
        );
        if (uploadedHeader != null) headerImageUrl = uploadedHeader;
      }
      final videoUrl = _uploadedVideoUrl.isNotEmpty
          ? _uploadedVideoUrl
          : _videoUrlController.text.trim();

      await FirebaseFirestore.instance.collection('courses').add({
        'title_ku': _titleKuController.text.trim(),
        'title_en': _titleEnController.text.trim(),
        'title_ar': _titleArController.text.trim(),
        'description_ku': _descKuController.text.trim(),
        'description_en': _descEnController.text.trim(),
        'description_ar': _descArController.text.trim(),
        'price': double.tryParse(_priceController.text) ?? 0,
        'totalHours': int.tryParse(_hoursController.text) ?? 0,
        'category': _buildCategoryValue(),
        'category_en': _categoryType == 'general' ? (_generalCategories[_selectedGeneralCategory]?['en'] ?? '') : '',
        'category_ar': _categoryType == 'general' ? (_generalCategories[_selectedGeneralCategory]?['ar'] ?? '') : '',
        'level': _selectedLevel,
        'instructor': user?.email ?? '',
        'instructorId': user?.uid ?? '',
        'thumbnail': thumbnailUrl,
        'headerImage': headerImageUrl,
        'previewVideo': videoUrl,
        'headerType': _headerType,
        'rating': 0.0,
        'totalStudents': 0,
        'totalLessons': 0,
        'isPublished': true,
        'courseColor': _selectedColor,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ کۆرس زیادکرا!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('هەڵە: \$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('زیادکردنی کۆرسی نوێ')),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // Header Media Section
              _sectionTitle('هێدەری کۆرس (وێنە یان ڤیدیۆ)'),
              const SizedBox(height: 8),



              // Card image picker
              const Text('وێنەی کارت', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Stack(
                children: [
                  GestureDetector(
                    onTap: _pickThumbnail,
                    child: Container(
                      width: double.infinity,
                      height: 130,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                        image: _thumbnailBytes != null
                            ? DecorationImage(image: MemoryImage(_thumbnailBytes!), fit: BoxFit.cover)
                            : null,
                      ),
                      child: _thumbnailBytes == null
                          ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(Icons.add_photo_alternate, size: 40, color: Colors.grey.shade400),
                              const SizedBox(height: 6),
                              Text('وێنەی کارت هەڵبژێرە', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                            ])
                          : const SizedBox(),
                    ),
                  ),
                  if (_thumbnailBytes != null)
                    Positioned(
                      top: 6, right: 6,
                      child: GestureDetector(
                        onTap: () => setState(() { _thumbnailBytes = null; _thumbnailFileName = null; }),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                          child: const Icon(Icons.delete, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  if (_thumbnailBytes != null)
                    Positioned(
                      bottom: 6, right: 6,
                      child: GestureDetector(
                        onTap: _pickThumbnail,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.edit, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Header background image picker
              const Text('وێنەی پاشبنه‌مای هێدەر', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Stack(
                children: [
                  GestureDetector(
                    onTap: _pickHeaderImage,
                    child: Container(
                      width: double.infinity,
                      height: 130,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                        image: _headerImageBytes != null
                            ? DecorationImage(image: MemoryImage(_headerImageBytes!), fit: BoxFit.cover)
                            : null,
                      ),
                      child: _headerImageBytes == null
                          ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(Icons.wallpaper_rounded, size: 40, color: Colors.grey.shade400),
                              const SizedBox(height: 6),
                              Text('وێنەی پاشبنه‌ما هەڵبژێرە', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                            ])
                          : const SizedBox(),
                    ),
                  ),
                  if (_headerImageBytes != null)
                    Positioned(
                      top: 6, right: 6,
                      child: GestureDetector(
                        onTap: () => setState(() { _headerImageBytes = null; _headerImageFileName = null; }),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                          child: const Icon(Icons.delete, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  if (_headerImageBytes != null)
                    Positioned(
                      bottom: 6, right: 6,
                      child: GestureDetector(
                        onTap: _pickHeaderImage,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.edit, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                ],
              ),

              // Video picker
              if (_headerType == 'video') ...[
                // Video preview if uploaded
                if (_uploadedVideoUrl.isNotEmpty || _videoUrlController.text.isNotEmpty)
                  Container(
                    width: double.infinity,
                    height: 200,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        children: [
                          SizedBox.expand(
                            child: VideoPlayerWidget(
                              videoUrl: _uploadedVideoUrl.isNotEmpty
                                  ? _uploadedVideoUrl
                                  : _videoUrlController.text,
                              isNetwork: true,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle,
                                      color: Colors.white, size: 14),
                                  SizedBox(width: 4),
                                  Text('✅ ڤیدیۆ بارکرا',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Uploaded video display with delete
                if (_uploadedVideoUrl.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.success),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: AppColors.success),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _uploadedVideoUrl,
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(() => _uploadedVideoUrl = ''),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.delete,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Upload video button
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _uploadedVideoUrl.isNotEmpty
                            ? Icons.check_circle
                            : Icons.video_library,
                        size: 48,
                        color: _uploadedVideoUrl.isNotEmpty
                            ? AppColors.success
                            : Colors.grey.shade400,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _uploadedVideoUrl.isNotEmpty
                            ? '✅ ڤیدیۆ بارکرا'
                            : 'ڤیدیۆی کۆرس هەڵبژێرە',
                        style: TextStyle(
                          color: _uploadedVideoUrl.isNotEmpty
                              ? AppColors.success
                              : Colors.grey.shade600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        icon: _isUploadingVideo
                            ? const SizedBox(
                                width: 18, height: 18,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Icon(Icons.upload_file),
                        label: Text(_isUploadingVideo
                            ? 'باردەکرێت...'
                            : _uploadedVideoUrl.isNotEmpty
                                ? 'گۆڕینی ڤیدیۆ'
                                : 'هەڵبژاردنی ڤیدیۆ'),
                        onPressed: _isUploadingVideo ? null : _pickAndUploadVideo,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // OR paste URL
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey.shade300)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('یان',
                          style: TextStyle(color: Colors.grey.shade500)),
                    ),
                    Expanded(child: Divider(color: Colors.grey.shade300)),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _videoUrlController,
                  decoration: const InputDecoration(
                    labelText: 'لینکی ڤیدیۆ (YouTube/Drive)',
                    prefixIcon: Icon(Icons.link),
                    border: OutlineInputBorder(),
                    hintText: 'https://youtube.com/...',
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Title section
              _sectionTitle('سەردێڕی کۆرس'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleKuController,
                decoration: const InputDecoration(
                  labelText: 'ناونیشان بە کوردی *',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleEnController,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'Title in English',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleArController,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(
                  labelText: 'العنوان بالعربية',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              // Description
              _sectionTitle('وەسف'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descKuController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'وەسف بە کوردی',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descEnController,
                maxLines: 3,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'Description in English',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descArController,
                maxLines: 3,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(
                  labelText: 'الوصف بالعربية',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              // Category Section
              _sectionTitle('پۆل'),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() { _categoryType = 'general'; _selectedSchoolClass = null; _selectedSchoolBranch = null; }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _categoryType == 'general' ? AppColors.primary : Colors.grey.shade100,
                        borderRadius: const BorderRadius.horizontal(left: Radius.circular(10)),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.category, color: _categoryType == 'general' ? Colors.white : AppColors.primary, size: 18),
                        const SizedBox(width: 6),
                        Text('گشتی', style: TextStyle(color: _categoryType == 'general' ? Colors.white : AppColors.primary, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() { _categoryType = 'school'; }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _categoryType == 'school' ? AppColors.primary : Colors.grey.shade100,
                        borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.school, color: _categoryType == 'school' ? Colors.white : AppColors.primary, size: 18),
                        const SizedBox(width: 6),
                        Text('قوتابخانە', style: TextStyle(color: _categoryType == 'school' ? Colors.white : AppColors.primary, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              if (_categoryType == 'general') ...[
                DropdownButtonFormField<String>(
                  value: _selectedGeneralCategory,
                  decoration: const InputDecoration(
                    labelText: 'پۆلی گشتی',
                    prefixIcon: Icon(Icons.category),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'computer', child: Text('کۆمپیووتەر')),
                    DropdownMenuItem(value: 'business', child: Text('بازرگانی')),
                    DropdownMenuItem(value: 'languages', child: Text('زمان')),
                    DropdownMenuItem(value: 'scientific', child: Text('زانستی')),
                    DropdownMenuItem(value: 'arts', child: Text('هونەر')),
                    DropdownMenuItem(value: 'music', child: Text('موزیک')),
                    DropdownMenuItem(value: 'religion', child: Text('ئەیین')),
                    DropdownMenuItem(value: 'health', child: Text('تەندروستی')),
                    DropdownMenuItem(value: 'history', child: Text('مێژوو')),
                    DropdownMenuItem(value: 'sports', child: Text('وەرزش')),
                  ],
                  onChanged: (v) => setState(() => _selectedGeneralCategory = v!),
                ),
              ],
              if (_categoryType == 'school') ...[
                const Text('پۆلی خوێندن', style: TextStyle(fontSize: 13, color: Colors.grey)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: List.generate(12, (i) {
                    final classNum = (i + 1).toString();
                    final isSelected = _selectedSchoolClass == classNum;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _selectedSchoolClass = classNum;
                        if (!['10','11','12'].contains(classNum)) _selectedSchoolBranch = null;
                      }),
                      child: Container(
                        width: 52, height: 52,
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isSelected ? AppColors.primary : Colors.grey.shade300),
                        ),
                        child: Center(child: Text(classNum,
                          style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.bold, fontSize: 16))),
                      ),
                    );
                  }),
                ),
                if (['10','11','12'].contains(_selectedSchoolClass)) ...[
                  const SizedBox(height: 12),
                  const Text('لق', style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedSchoolBranch = 'science'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _selectedSchoolBranch == 'science' ? AppColors.primary : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _selectedSchoolBranch == 'science' ? AppColors.primary : Colors.grey.shade300),
                          ),
                          child: Center(child: Text('زانستی',
                            style: TextStyle(color: _selectedSchoolBranch == 'science' ? Colors.white : Colors.black87, fontWeight: FontWeight.bold))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedSchoolBranch = 'literary'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _selectedSchoolBranch == 'literary' ? AppColors.primary : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _selectedSchoolBranch == 'literary' ? AppColors.primary : Colors.grey.shade300),
                          ),
                          child: Center(child: Text('وێژەیی',
                            style: TextStyle(color: _selectedSchoolBranch == 'literary' ? Colors.white : Colors.black87, fontWeight: FontWeight.bold))),
                        ),
                      ),
                    ),
                  ]),
                ],
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedLevel,
                decoration: const InputDecoration(
                  labelText: 'ئاست',
                  prefixIcon: Icon(Icons.signal_cellular_alt),
                  border: OutlineInputBorder(),
                ),
                items: _levels
                    .map((l) => DropdownMenuItem(
                          value: l,
                          child: Text(l),
                        ))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedLevel = v!),
              ),
              const SizedBox(height: 20),

              // Price & Hours
              _sectionTitle('ڕەنگی کارتی کۆرس'),
              const SizedBox(height: 8),
              _buildColorPicker(
                _selectedColor,
                (color) => setState(() => _selectedColor = color),
                _hexColorController,
              ),
              const SizedBox(height: 20),
              _sectionTitle('نرخ و ماوە'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'نرخ (0 = بەخۆراو)',
                        prefixIcon: Icon(Icons.attach_money),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _hoursController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'کاتژمێر',
                        prefixIcon: Icon(Icons.schedule),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.rocket_launch),
                  label: Text(
                    _isLoading
                        ? 'پاشەکەوتدەکرێت...'
                        : 'بڵاوکردنەوەی کۆرس',
                    style: const TextStyle(fontSize: 16),
                  ),
                  onPressed: _isLoading ? null : _saveCourse,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }

  Widget _buildColorPicker(int selectedColor, Function(int) onColorSelected, TextEditingController hexCtrl) {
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
              '#' + hexCtrl.text.toUpperCase(),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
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
                hexCtrl.text = colorValue.toRadixString(16).substring(2).toUpperCase();
                onColorSelected(colorValue);
              },
              child: Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: Color(colorValue),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected ? Colors.white : Colors.transparent,
                    width: 2,
                  ),
                  boxShadow: isSelected ? [
                    BoxShadow(color: Color(colorValue).withOpacity(0.6), blurRadius: 6, spreadRadius: 1)
                  ] : [],
                ),
                child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Container(
              width: 40, height: 40,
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
                  labelText: 'کۆدی ڕەنگ (Hex)',
                  prefixText: '#',
                  hintText: '0080C2',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (val) {
                  if (val.length == 6) {
                    try {
                      final color = int.parse('FF' + val, radix: 16);
                      onColorSelected(color);
                    } catch (_) {}
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
