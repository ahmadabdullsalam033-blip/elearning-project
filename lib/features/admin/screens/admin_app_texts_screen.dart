import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminAppTextsScreen extends StatefulWidget {
  const AdminAppTextsScreen({super.key});
  @override
  State<AdminAppTextsScreen> createState() => _AdminAppTextsScreenState();
}

class _AdminAppTextsScreenState extends State<AdminAppTextsScreen> {
  final _db = FirebaseFirestore.instance;
  bool _loading = false;

  // Controllers for About
  final _aboutKuCtrl = TextEditingController();
  final _aboutArCtrl = TextEditingController();
  final _aboutEnCtrl = TextEditingController();

  // Controllers for Location
  final _locationKuCtrl = TextEditingController();
  final _locationArCtrl = TextEditingController();
  final _locationEnCtrl = TextEditingController();
  final _locationUrlCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  // Controllers for News
  final List<Map<String, TextEditingController>> _newsItems = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final doc = await _db.collection('app_settings').doc('texts').get();
      if (doc.exists) {
        final data = doc.data()!;
        _aboutKuCtrl.text = data['about_ku'] ?? '';
        _aboutArCtrl.text = data['about_ar'] ?? '';
        _aboutEnCtrl.text = data['about_en'] ?? '';
        _locationKuCtrl.text = data['location_ku'] ?? '';
        _locationArCtrl.text = data['location_ar'] ?? '';
        _locationEnCtrl.text = data['location_en'] ?? '';
        _locationUrlCtrl.text = data['location_url'] ?? '';
        _emailCtrl.text = data['email'] ?? '';
        _phoneCtrl.text = data['phone'] ?? '';
        final news = data['news'] as List<dynamic>? ?? [];
        for (final n in news) {
          _newsItems.add({
            'ku': TextEditingController(text: n['ku'] ?? ''),
            'ar': TextEditingController(text: n['ar'] ?? ''),
            'en': TextEditingController(text: n['en'] ?? ''),
          });
        }
      }
    } catch (e) {
      debugPrint('Load error: $e');
    }
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      await _db.collection('app_settings').doc('texts').set({
        'about_ku': _aboutKuCtrl.text.trim(),
        'about_ar': _aboutArCtrl.text.trim(),
        'about_en': _aboutEnCtrl.text.trim(),
        'location_ku': _locationKuCtrl.text.trim(),
        'location_ar': _locationArCtrl.text.trim(),
        'location_en': _locationEnCtrl.text.trim(),
        'location_url': _locationUrlCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'news': _newsItems.map((n) => {
          'ku': n['ku']!.text.trim(),
          'ar': n['ar']!.text.trim(),
          'en': n['en']!.text.trim(),
        }).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Saved successfully!'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Texts'),
        backgroundColor: const Color(0xFF0061AF),
        foregroundColor: Colors.white,
        actions: [
          _loading
            ? const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : IconButton(icon: const Icon(Icons.save_rounded), onPressed: _save, tooltip: 'Save'),
        ],
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('ℹ️ About Us / دەربارەمان'),
              _field(_aboutKuCtrl, 'Kurdish کوردی', maxLines: 4),
              _field(_aboutArCtrl, 'Arabic عربی', maxLines: 4),
              _field(_aboutEnCtrl, 'English', maxLines: 4),
              const SizedBox(height: 24),
              _sectionTitle('📍 Location / شوێن'),
              _field(_locationKuCtrl, 'Kurdish کوردی'),
              _field(_locationArCtrl, 'Arabic عربی'),
              _field(_locationEnCtrl, 'English'),
              _field(_locationUrlCtrl, 'Google Maps URL'),
              _field(_emailCtrl, 'Email'),
              _field(_phoneCtrl, 'Phone Number'),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _sectionTitle('📰 News / هەواڵ'),
                  TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Add News'),
                    onPressed: () => setState(() => _newsItems.add({
                      'ku': TextEditingController(),
                      'ar': TextEditingController(),
                      'en': TextEditingController(),
                    })),
                  ),
                ],
              ),
              ..._newsItems.asMap().entries.map((entry) {
                final i = entry.key;
                final n = entry.value;
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('News ${i + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.delete_rounded, color: Colors.red),
                          onPressed: () => setState(() => _newsItems.removeAt(i)),
                        ),
                      ]),
                      _field(n['ku']!, 'Kurdish کوردی'),
                      _field(n['ar']!, 'Arabic عربی'),
                      _field(n['en']!, 'English'),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Save All Changes', style: TextStyle(fontSize: 16)),
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0061AF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0061AF))),
    );
  }

  Widget _field(TextEditingController ctrl, String label, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF0061AF), width: 2)),
          filled: true, fillColor: Colors.grey.shade50,
        ),
      ),
    );
  }
}
