import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/upload_service.dart';

class InstructorProfileScreen extends StatefulWidget {
  const InstructorProfileScreen({super.key});

  @override
  State<InstructorProfileScreen> createState() => _InstructorProfileScreenState();
}

class _InstructorProfileScreenState extends State<InstructorProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  final _nameController = TextEditingController();
  final _titleController = TextEditingController();
  final _bioKuController = TextEditingController();
  final _bioEnController = TextEditingController();
  final _bioArController = TextEditingController();
  final _specialityKuController = TextEditingController();
  final _specialityEnController = TextEditingController();
  final _specialityArController = TextEditingController();
  final _phoneController = TextEditingController();
  final _websiteController = TextEditingController();

  String _photoUrl = '';
  Uint8List? _newPhotoBytes;
  String? _newPhotoName;
  bool _isLoading = false;
  bool _isUploading = false;
  bool _dataLoaded = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));

    _loadProfile();
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    _titleController.dispose();
    _bioKuController.dispose();
    _bioEnController.dispose();
    _bioArController.dispose();
    _specialityKuController.dispose();
    _specialityEnController.dispose();
    _specialityArController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data() ?? {};
      setState(() {
        _nameController.text = data['name'] ?? '';
        _titleController.text = data['title'] ?? '';
        _bioKuController.text = data['bio_ku'] ?? data['bio'] ?? '';
        _bioEnController.text = data['bio_en'] ?? '';
        _bioArController.text = data['bio_ar'] ?? '';
        _specialityKuController.text = data['speciality_ku'] ?? '';
        _specialityEnController.text = data['speciality_en'] ?? '';
        _specialityArController.text = data['speciality_ar'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        _websiteController.text = data['website'] ?? '';
        _photoUrl = data['photo'] ?? '';
        _dataLoaded = true;
      });
      _animController.forward();
    } catch (e) {
      setState(() => _dataLoaded = true);
      _animController.forward();
    }
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _newPhotoBytes = bytes;
        _newPhotoName = picked.name;
      });
    }
  }

  Future<void> _deletePhoto() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('سڕینەوەی وێنە'),
        content: const Text('دڵنیایت لە سڕینەوەی وێنەکەت؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('نەخێر'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('بەڵێ'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() {
        _photoUrl = '';
        _newPhotoBytes = null;
        _newPhotoName = null;
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      String photoUrl = _photoUrl;
      if (_newPhotoBytes != null) {
        setState(() => _isUploading = true);
        final uploaded = await UploadService.uploadImage(
          imageBytes: _newPhotoBytes!,
          fileName: _newPhotoName ?? 'profile.jpg',
        );
        if (uploaded != null) photoUrl = uploaded;
        setState(() => _isUploading = false);
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'name': _nameController.text.trim(),
        'title': _titleController.text.trim(),
        'bio_ku': _bioKuController.text.trim(),
        'bio_en': _bioEnController.text.trim(),
        'bio_ar': _bioArController.text.trim(),
        'bio': _bioKuController.text.trim(),
        'speciality_ku': _specialityKuController.text.trim(),
        'speciality_en': _specialityEnController.text.trim(),
        'speciality_ar': _specialityArController.text.trim(),
        'phone': _phoneController.text.trim(),
        'website': _websiteController.text.trim(),
        'photo': photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ پرۆفایل نوێکرایەوە!'),
            backgroundColor: AppColors.success,
          ),
        );
        setState(() => _photoUrl = photoUrl);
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
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      body: !_dataLoaded
          ? const Center(child: CircularProgressIndicator())
          : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: CustomScrollView(
                  slivers: [
                    // App Bar with photo
                    SliverAppBar(
                      expandedHeight: 220,
                      pinned: true,
                      leading: IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                        onPressed: () => context.go('/instructor'),
                      ),
                      flexibleSpace: FlexibleSpaceBar(
                        background: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.primaryDeep,
                                AppColors.primaryDark,
                                AppColors.primary,
                              ],
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 40),
                              // Profile photo with animation
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.0, end: 1.0),
                                duration: const Duration(milliseconds: 800),
                                curve: Curves.elasticOut,
                                builder: (context, value, child) {
                                  return Transform.scale(
                                    scale: value,
                                    child: child,
                                  );
                                },
                                child: Stack(
                                  children: [
                                    GestureDetector(
                                      onTap: _pickPhoto,
                                      child: Container(
                                        width: 90, height: 90,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: Colors.white, width: 3),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.2),
                                              blurRadius: 10,
                                            ),
                                          ],
                                        ),
                                        child: ClipOval(
                                          child: _newPhotoBytes != null
                                              ? Image.memory(_newPhotoBytes!,
                                                  fit: BoxFit.cover)
                                              : _photoUrl.isNotEmpty
                                                  ? Image.network(_photoUrl,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, __, ___) =>
                                                          const Icon(Icons.person,
                                                              color: Colors.white,
                                                              size: 45))
                                                  : Container(
                                                      color: Colors.white.withOpacity(0.2),
                                                      child: const Icon(Icons.person,
                                                          color: Colors.white,
                                                          size: 45)),
                                        ),
                                      ),
                                    ),
                                    // Edit button
                                    Positioned(
                                      bottom: 0, right: 0,
                                      child: GestureDetector(
                                        onTap: _pickPhoto,
                                        child: Container(
                                          width: 28, height: 28,
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: Colors.white, width: 2),
                                          ),
                                          child: const Icon(Icons.camera_alt,
                                              color: Colors.white, size: 14),
                                        ),
                                      ),
                                    ),
                                    // Delete button
                                    if (_photoUrl.isNotEmpty ||
                                        _newPhotoBytes != null)
                                      Positioned(
                                        top: 0, right: 0,
                                        child: GestureDetector(
                                          onTap: _deletePhoto,
                                          child: Container(
                                            width: 24, height: 24,
                                            decoration: BoxDecoration(
                                              color: Colors.red,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                  color: Colors.white, width: 2),
                                            ),
                                            child: const Icon(Icons.close,
                                                color: Colors.white, size: 12),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _nameController.text.isEmpty
                                    ? 'ناوی مامۆستا'
                                    : _nameController.text,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      title: Text(locale.isKurdish
                          ? 'پرۆفایلی مامۆستا'
                          : locale.isArabic
                              ? 'ملف المدرس'
                              : 'Instructor Profile'),
                    ),

                    // Form content
                    SliverPadding(
                      padding: const EdgeInsets.all(16),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // Basic Info
                          _sectionCard(
                            title: locale.isKurdish
                                ? 'زانیاری سەرەکی'
                                : locale.isArabic
                                    ? 'المعلومات الأساسية'
                                    : 'Basic Info',
                            icon: Icons.person,
                            color: AppColors.primary,
                            children: [
                              _field(
                                  _nameController,
                                  locale.isKurdish ? 'ناو' : locale.isArabic ? 'الاسم' : 'Name',
                                  Icons.person),
                              const SizedBox(height: 12),
                              _field(
                                  _titleController,
                                  locale.isKurdish ? 'ناونیشان' : locale.isArabic ? 'اللقب' : 'Title',
                                  Icons.work),
                              const SizedBox(height: 12),
                              _field(
                                  _phoneController,
                                  locale.isKurdish ? 'ژمارە تەلەفۆن' : locale.isArabic ? 'الهاتف' : 'Phone',
                                  Icons.phone,
                                  keyboardType: TextInputType.phone),
                              const SizedBox(height: 12),
                              _field(
                                  _websiteController,
                                  locale.isKurdish ? 'ماڵپەڕ' : locale.isArabic ? 'الموقع' : 'Website',
                                  Icons.language,
                                  keyboardType: TextInputType.url),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Speciality
                          _sectionCard(
                            title: locale.isKurdish
                                ? 'پسپۆری'
                                : locale.isArabic
                                    ? 'التخصص'
                                    : 'Speciality',
                            icon: Icons.star,
                            color: Colors.orange,
                            children: [
                              _field(_specialityKuController,
                                  'پسپۆری بە کوردی 🇮🇶', Icons.star),
                              const SizedBox(height: 12),
                              _field(_specialityEnController,
                                  'Speciality in English 🇬🇧', Icons.star,
                                  isLTR: true),
                              const SizedBox(height: 12),
                              _field(_specialityArController,
                                  'التخصص بالعربية 🇸🇦', Icons.star,
                                  isRTL: true),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Bio Kurdish
                          _sectionCard(
                            title: 'بیوگرافی 🇮🇶',
                            icon: Icons.description,
                            color: const Color(0xFF2E7D32),
                            children: [
                              _field(_bioKuController,
                                  'بیوگرافی بە کوردی', Icons.description,
                                  maxLines: 4),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Bio English
                          _sectionCard(
                            title: 'Biography 🇬🇧',
                            icon: Icons.description,
                            color: const Color(0xFF1565C0),
                            children: [
                              _field(_bioEnController,
                                  'Biography in English', Icons.description,
                                  maxLines: 4, isLTR: true),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Bio Arabic
                          _sectionCard(
                            title: 'السيرة الذاتية 🇸🇦',
                            icon: Icons.description,
                            color: const Color(0xFF6A1B9A),
                            children: [
                              _field(_bioArController,
                                  'السيرة الذاتية بالعربية',
                                  Icons.description,
                                  maxLines: 4, isRTL: true),
                            ],
                          ),
                          const SizedBox(height: 32),

                          // Save button
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.0, end: 1.0),
                            duration: const Duration(milliseconds: 1000),
                            curve: Curves.elasticOut,
                            builder: (context, value, child) {
                              return Transform.scale(
                                scale: value,
                                child: child,
                              );
                            },
                            child: ElevatedButton.icon(
                              icon: _isLoading
                                  ? const SizedBox(
                                      width: 20, height: 20,
                                      child: CircularProgressIndicator(
                                          color: Colors.white, strokeWidth: 2))
                                  : const Icon(Icons.save_rounded),
                              label: Text(
                                _isLoading
                                    ? (locale.isKurdish
                                        ? 'پاشەکەوتدەکرێت...'
                                        : locale.isArabic
                                            ? 'جاري الحفظ...'
                                            : 'Saving...')
                                    : (locale.isKurdish
                                        ? 'پاشەکەوتکردن'
                                        : locale.isArabic
                                            ? 'حفظ'
                                            : 'Save Profile'),
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              onPressed: _isLoading ? null : _saveProfile,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 54),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(opacity: value, child: child);
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 4, height: 20,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon, color: color, size: 18),
                  const SizedBox(width: 8),
                  Text(title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: children),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool isLTR = false,
    bool isRTL = false,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textDirection: isLTR
          ? TextDirection.ltr
          : isRTL
              ? TextDirection.rtl
              : null,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }
}
