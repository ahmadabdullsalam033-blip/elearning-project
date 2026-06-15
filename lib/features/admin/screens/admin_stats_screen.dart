import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';

class AdminStatsScreen extends StatefulWidget {
  const AdminStatsScreen({super.key});
  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

class _AdminStatsScreenState extends State<AdminStatsScreen> {
  final _coursesCtrl = TextEditingController();
  final _studentsCtrl = TextEditingController();
  final _instructorsCtrl = TextEditingController();
  final _ratingCtrl = TextEditingController();
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  @override
  void dispose() {
    _coursesCtrl.dispose();
    _studentsCtrl.dispose();
    _instructorsCtrl.dispose();
    _ratingCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance.collection('app_settings').doc('stats').get();
      if (doc.exists) {
        final data = doc.data()!;
        _coursesCtrl.text = data['courses'] ?? '100+';
        _studentsCtrl.text = data['students'] ?? '5K+';
        _instructorsCtrl.text = data['instructors'] ?? '50+';
        _ratingCtrl.text = data['rating'] ?? '4.9';
      } else {
        _coursesCtrl.text = '100+';
        _studentsCtrl.text = '5K+';
        _instructorsCtrl.text = '50+';
        _ratingCtrl.text = '4.9';
      }
    } catch (e) { debugPrint('Error: \$e'); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('app_settings').doc('stats').set({
        'courses': _coursesCtrl.text.trim(),
        'students': _studentsCtrl.text.trim(),
        'instructors': _instructorsCtrl.text.trim(),
        'rating': _ratingCtrl.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('\u2705 پاشەکەوتکرا'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('\u274c هەڵە: \$e'), backgroundColor: Colors.red));
    } finally { if (mounted) setState(() => _isSaving = false); }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0061AF),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/admin'),
        ),
        title: Text(locale.isKurdish ? 'ئامارەکان' : locale.isArabic ? 'الإحصاءات' : 'Landing Stats'),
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
                const SizedBox(height: 8),
                _statField(_coursesCtrl, Icons.play_circle_rounded, const Color(0xFF0061AF),
                  locale.isKurdish ? 'کۆرسەکان' : 'Courses', '100+'),
                _statField(_studentsCtrl, Icons.people_rounded, Colors.orange,
                  locale.isKurdish ? 'قوتابیان' : 'Students', '5K+'),
                _statField(_instructorsCtrl, Icons.school_rounded, Colors.purple,
                  locale.isKurdish ? 'مامۆستایان' : 'Instructors', '50+'),
                _statField(_ratingCtrl, Icons.star_rounded, Colors.amber,
                  locale.isKurdish ? 'ڕیتینگ' : 'Rating', '4.9'),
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
                    child: Text(locale.isKurdish ? 'پاشەکەوتکردن' : 'Save Changes',
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ),
    );
  }

  Widget _statField(TextEditingController ctrl, IconData icon, Color color, String label, String hint) {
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
            width: 48, height: 48,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: ctrl,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: hint,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: color, width: 1.5)),
              ),
            ),
          ])),
        ]),
      ),
    );
  }
}
