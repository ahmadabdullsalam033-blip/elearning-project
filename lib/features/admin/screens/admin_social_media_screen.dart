import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';

class AdminSocialMediaScreen extends StatefulWidget {
  const AdminSocialMediaScreen({super.key});
  @override
  State<AdminSocialMediaScreen> createState() => _AdminSocialMediaScreenState();
}

class _AdminSocialMediaScreenState extends State<AdminSocialMediaScreen> {
  final _fbCtrl = TextEditingController();
  final _igCtrl = TextEditingController();
  final _ytCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  final _vbCtrl = TextEditingController();
  final _tgCtrl = TextEditingController();
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _fbCtrl.dispose(); _igCtrl.dispose(); _ytCtrl.dispose();
    _waCtrl.dispose(); _vbCtrl.dispose(); _tgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance.collection('app_settings').doc('social_media').get();
      if (doc.exists) {
        final data = doc.data()!;
        _fbCtrl.text = data['facebook'] ?? '';
        _igCtrl.text = data['instagram'] ?? '';
        _ytCtrl.text = data['youtube'] ?? '';
        _waCtrl.text = data['whatsapp'] ?? '';
        _vbCtrl.text = data['viber'] ?? '';
        _tgCtrl.text = data['telegram'] ?? '';
      }
    } catch (e) { debugPrint('Load error: \$e'); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('app_settings').doc('social_media').set({
        'facebook':  _fbCtrl.text.trim(),
        'instagram': _igCtrl.text.trim(),
        'youtube':   _ytCtrl.text.trim(),
        'whatsapp':  _waCtrl.text.trim(),
        'viber':     _vbCtrl.text.trim(),
        'telegram':  _tgCtrl.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ پاشەکەوتکرا'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ هەڵە: \$e'), backgroundColor: Colors.red));
    } finally { if (mounted) setState(() => _isSaving = false); }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0061AF),
        foregroundColor: Colors.white,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded), onPressed: () => context.go('/admin')),
        title: Text(locale.isKurdish ? 'میدیای کۆمەڵایەتی' : locale.isArabic ? 'وسائل التواصل' : 'Social Media'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('پاشەکەوت', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                _socialField(_fbCtrl, Icons.facebook_rounded, const Color(0xFF1877F2), 'Facebook', 'https://facebook.com/...'),
                _socialField(_igCtrl, Icons.camera_alt_rounded, const Color(0xFFE1306C), 'Instagram', 'https://instagram.com/...'),
                _socialField(_ytCtrl, Icons.play_circle_fill_rounded, const Color(0xFFFF0000), 'YouTube', 'https://youtube.com/...'),
                _socialField(_waCtrl, Icons.chat_rounded, const Color(0xFF25D366), 'WhatsApp', 'https://wa.me/964...'),
                _socialField(_vbCtrl, Icons.phone_in_talk_rounded, const Color(0xFF7360F2), 'Viber', 'viber://chat?number=...'),
                _socialField(_tgCtrl, Icons.send_rounded, const Color(0xFF2AABEE), 'Telegram', 'https://t.me/...'),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0061AF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(locale.isKurdish ? 'پاشەکەوتکردن' : locale.isArabic ? 'حفظ' : 'Save Changes',
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ),
    );
  }

  Widget _socialField(TextEditingController ctrl, IconData icon, Color color, String label, String hint) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0D1B6E))),
              const SizedBox(height: 6),
              TextField(
                controller: ctrl,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: color, width: 1.5)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
