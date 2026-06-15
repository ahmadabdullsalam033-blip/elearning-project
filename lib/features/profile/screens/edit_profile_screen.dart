import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/upload_service.dart';
import 'package:go_router/go_router.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState
    extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();
  final _bioEnController = TextEditingController();
  final _bioArController = TextEditingController();
  final _titleController = TextEditingController();
  final _specialityKuController = TextEditingController();
  final _specialityEnController = TextEditingController();
  final _specialityArController = TextEditingController();
  bool _isLoading = false;
  bool _isDataLoaded = false;
  String _photoUrl = '';
  Uint8List? _webImageBytes;
  String? _imageFileName;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (mounted) {
        final data = doc.data() ?? {};
        _nameController.text = data['name'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        _bioController.text = data['bio_ku'] ?? data['bio'] ?? '';
        _bioEnController.text = data['bio_en'] ?? '';
        _bioArController.text = data['bio_ar'] ?? '';
        _specialityKuController.text = data['speciality_ku'] ?? '';
        _specialityEnController.text = data['speciality_en'] ?? '';
        _specialityArController.text = data['speciality_ar'] ?? '';
        _titleController.text = data['title'] ?? '';
        _photoUrl = data['photo'] ?? '';
        setState(() => _isDataLoaded = true);
      }
    } catch (e) {
      if (mounted) setState(() => _isDataLoaded = true);
    }
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _webImageBytes = bytes;
          _imageFileName = picked.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('هەڵە: $e')),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.read<LocaleProvider>().isKurdish ? 'تکایە داخل بە' : context.read<LocaleProvider>().isArabic ? 'الرجاء تسجيل الدخول' : 'Please log in')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? newPhotoUrl;

      // Upload image if selected
      if (_webImageBytes != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('وێنەکە باردەکرێت...'),
              ],
            ),
            duration: Duration(seconds: 30),
          ),
        );

        newPhotoUrl = await UploadService.uploadImage(
          imageBytes: _webImageBytes!,
          fileName: _imageFileName ?? 'profile.jpg',
        );

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }

      // Build update data
      final updateData = <String, dynamic>{
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'bio_ku': _bioController.text.trim(),
        'bio_en': _bioEnController.text.trim(),
        'bio_ar': _bioArController.text.trim(),
        'bio': _bioController.text.trim(),
        'speciality_ku': _specialityKuController.text.trim(),
        'speciality_en': _specialityEnController.text.trim(),
        'speciality_ar': _specialityArController.text.trim(),
        'title': _titleController.text.trim(),
        'email': user.email ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (newPhotoUrl != null && newPhotoUrl.isNotEmpty) {
        updateData['photo'] = newPhotoUrl;
      }

      debugPrint('Saving to Firestore: $updateData');

      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(updateData, SetOptions(merge: true));

      debugPrint('Saved successfully!');

      if (mounted) {
        setState(() {
          _isLoading = false;
          if (newPhotoUrl != null) _photoUrl = newPhotoUrl;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.read<LocaleProvider>().isKurdish ? '✅ پرۆفایل نوێکرایەوە!' : context.read<LocaleProvider>().isArabic ? '✅ تم تحديث الملف الشخصي!' : '✅ Profile updated!'),
            backgroundColor: AppColors.success,
            duration: Duration(seconds: 2),
          ),
        );

        await Future.delayed(const Duration(seconds: 2));
        if (mounted) context.go('/profile');
      }
    } catch (e) {
      debugPrint('Save error: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('هەڵە: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _changePassword() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.email == null) return;
    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: user!.email!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.read<LocaleProvider>().isKurdish ? '📧 ئیمەیڵی گۆڕینی وشەی نهێنی نێردرا!' : context.read<LocaleProvider>().isArabic ? '📧 تم إرسال بريد تغيير كلمة المرور!' : '📧 Password reset email sent!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('هەڵە: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _bioEnController.dispose();
    _bioArController.dispose();
    _specialityKuController.dispose();
    _specialityEnController.dispose();
    _specialityArController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Widget _buildAvatarContent(User? user) {
    if (_webImageBytes != null) {
      return Image.memory(_webImageBytes!, fit: BoxFit.cover);
    }
    if (_photoUrl.isNotEmpty) {
      return Image.network(
        _photoUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildInitials(user),
      );
    }
    return _buildInitials(user);
  }

  Widget _buildInitials(User? user) {
    final name = _nameController.text.isNotEmpty
        ? _nameController.text
        : user?.email ?? 'U';
    return Container(
      color: AppColors.primary,
      child: Center(
        child: Text(
          name.substring(0, 1).toUpperCase(),
          style: const TextStyle(
            fontSize: 48,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/profile'),
        ),
        title: Text(locale.tr('edit_profile')),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveProfile,
            child: _isLoading
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : Text(locale.isKurdish ? 'پاشەکەوتکردن' : locale.isArabic ? 'حفظ' : 'Save',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: !_isDataLoaded
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    // Avatar
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _pickImage,
                            child: Stack(
                              children: [
                                Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: AppColors.primary,
                                        width: 3),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withOpacity(0.3),
                                        blurRadius: 15,
                                        offset:
                                            const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: _buildAvatarContent(
                                        user),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white,
                                          width: 2),
                                    ),
                                    child: const Icon(
                                        Icons.camera_alt,
                                        color: Colors.white,
                                        size: 16),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            icon: const Icon(
                                Icons.photo_library,
                                size: 16),
                            label: const Text(
                                'گۆڕینی وێنەی پرۆفایل'),
                            onPressed: _pickImage,
                          ),
                          if (_webImageBytes != null)
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.success
                                    .withOpacity(0.1),
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle,
                                      color: AppColors.success,
                                      size: 14),
                                  SizedBox(width: 4),
                                  Text('وێنە هەڵبژێردرا ✅',
                                      style: TextStyle(
                                          color:
                                              AppColors.success,
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            user?.email ?? '',
                            style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    _sectionTitle(locale.isKurdish ? 'زانیاری کەسی' : locale.isArabic ? 'المعلومات الشخصية' : 'Personal Info'),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: locale.tr('full_name'),
                        prefixIcon: const Icon(
                            Icons.person_outlined),
                      ),
                      validator: (v) => v!.isNotEmpty
                          ? null
                          : locale.tr('error_name'),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: locale.isKurdish ? 'ژمارەی مۆبایل' : locale.isArabic ? 'رقم الموبايل' : 'Phone Number',
                        prefixIcon:
                            Icon(Icons.phone_outlined),
                        hintText: '+964 750 000 0000',
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: locale.isKurdish ? 'ناونیشانی کار' : locale.isArabic ? 'المسمى الوظيفي' : 'Job Title',
                        prefixIcon: Icon(Icons.work_outline),
                        hintText:
                            'وێنە: ئەندازیاری نەرمەواڵە',
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _bioController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: locale.isKurdish ? 'دەربارەی من' : locale.isArabic ? 'نبذة عني' : 'About Me',
                        prefixIcon:
                            Icon(Icons.info_outline),
                        hintText: locale.isKurdish ? 'کەمێک دەربارەی خۆت بنووسە...' : locale.isArabic ? 'اكتب نبذة عنك...' : 'Write something about yourself...',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 32),

                    _sectionTitle(locale.isKurdish ? 'ئەمنیەت' : locale.isArabic ? 'الأمان' : 'Security'),
                    const SizedBox(height: 12),

                    Card(
                      child: ListTile(
                        leading: const Icon(
                            Icons.lock_outlined,
                            color: AppColors.primary),
                        title: const Text(
                            'گۆڕینی وشەی نهێنی'),
                        subtitle: const Text(
                            'ئیمەیڵی گۆڕین دەنێردرێت'),
                        trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 14),
                        onTap: _changePassword,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Card(
                      child: ListTile(
                        leading: const Icon(
                            Icons.delete_outline,
                            color: AppColors.error),
                        title: const Text(
                          'سڕینەوەی هەژمار',
                          style: TextStyle(
                              color: AppColors.error),
                        ),
                        subtitle: const Text(
                            'ئەم کردارە گەرانەوەی نییە'),
                        trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 14),
                        onTap: () =>
                            _showDeleteDialog(context),
                      ),
                    ),
                    const SizedBox(height: 32),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ))
                            : const Icon(Icons.save),
                        label: Text(
                          _isLoading
                              ? 'پاشەکەوتدەکرێت...'
                              : 'پاشەکەوتکردنی گۆڕانکاریەکان',
                          style:
                              const TextStyle(fontSize: 16),
                        ),
                        onPressed:
                            _isLoading ? null : _saveProfile,
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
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
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryDark,
          ),
        ),
      ],
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('سڕینەوەی هەژمار'),
        content: const Text(
            'دڵنیایت؟ هەموو زانیاریەکانت دەسڕێنەوە.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('نەخێر'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error),
            onPressed: () async {
              try {
                final user =
                    FirebaseAuth.instance.currentUser;
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user?.uid)
                    .delete();
                await user?.delete();
                if (context.mounted) {
                  Navigator.pop(context);
                  Navigator.pop(context);
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(
                    SnackBar(
                        content: Text('هەڵە: $e')),
                  );
                }
              }
            },
            child: const Text('بەڵێ، بسڕەرەوە'),
          ),
        ],
      ),
    );
  }
}
