import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';

class AdminCouponsScreen extends StatefulWidget {
  const AdminCouponsScreen({super.key});

  @override
  State<AdminCouponsScreen> createState() =>
      _AdminCouponsScreenState();
}

class _AdminCouponsScreenState extends State<AdminCouponsScreen> {
  final _codeController = TextEditingController();
  final _descController = TextEditingController();
  final _valueController = TextEditingController();
  final _maxUsesController = TextEditingController();
  String _discountType = 'percentage';
  bool _isLoading = false;

  Future<void> _createCoupon() async {
    if (_codeController.text.isEmpty ||
        _valueController.text.isEmpty) {
      return;
    }
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('coupons')
          .add({
        'code': _codeController.text.toUpperCase().trim(),
        'description': _descController.text.trim(),
        'discountType': _discountType,
        'discountValue':
            double.tryParse(_valueController.text) ?? 0,
        'maxUses':
            int.tryParse(_maxUsesController.text) ?? 0,
        'usedCount': 0,
        'isActive': true,
        'expiresAt': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _codeController.clear();
      _descController.clear();
      _valueController.clear();
      _maxUsesController.clear();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Coupon created! 🎉'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showCreateDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('دروستکردنی کوپۆن'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _codeController,
                textCapitalization:
                    TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Coupon Code (e.g. SAVE20)',
                  prefixIcon: Icon(Icons.local_offer),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descController,
                decoration: const InputDecoration(
                  labelText: 'وەسف',
                  prefixIcon: Icon(Icons.description),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _discountType,
                decoration: const InputDecoration(
                    labelText: 'Discount Type'),
                items: const [
                  DropdownMenuItem(
                      value: 'percentage',
                      child: Text('Percentage (%)')),
                  DropdownMenuItem(
                      value: 'fixed',
                      child: Text('Fixed Amount (\$)')),
                ],
                onChanged: (v) =>
                    setState(() => _discountType = v!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _valueController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _discountType == 'percentage'
                      ? 'Discount %'
                      : 'Discount Amount \$',
                  prefixIcon:
                      const Icon(Icons.discount),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _maxUsesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Max Uses (0 = unlimited)',
                  prefixIcon: Icon(Icons.people),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('هەڵوەشاندنەوە'),
          ),
          ElevatedButton.icon(
            icon: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            label: const Text('دروستکردن'),
            onPressed: _isLoading ? null : _createCoupon,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    _descController.dispose();
    _valueController.dispose();
    _maxUsesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('بەڕێوەبردنی کوپۆنەکان')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('کوپۆنی نوێ'),
        onPressed: _showCreateDialog,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('coupons')
            .orderBy('createdAt', descending: true)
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
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_offer_outlined,
                      size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text('هیچ کوپۆنێک نییە'),
                  const SizedBox(height: 8),
                  const Text(
                      'Click + to create your first coupon',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final isActive = data['isActive'] ?? true;
              final discountType =
                  data['discountType'] ?? 'percentage';
              final discountValue =
                  (data['discountValue'] ?? 0).toDouble();
              final usedCount = data['usedCount'] ?? 0;
              final maxUses = data['maxUses'] ?? 0;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primary
                                  : Colors.grey,
                              borderRadius:
                                  BorderRadius.circular(8),
                            ),
                            child: Text(
                              data['code'] ?? '',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  letterSpacing: 2),
                            ),
                          ),
                          const Spacer(),
                          Switch(
                            value: isActive,
                            onChanged: (v) =>
                                doc.reference
                                    .update({'isActive': v}),
                            activeThumbColor: AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (data['description'] != null &&
                          data['description']
                              .toString()
                              .isNotEmpty)
                        Text(data['description'],
                            style: const TextStyle(
                                color: Colors.grey)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _infoChip(
                            discountType == 'percentage'
                                ? '$discountValue% OFF'
                                : '\$$discountValue OFF',
                            Icons.discount,
                            AppColors.success,
                          ),
                          const SizedBox(width: 8),
                          _infoChip(
                            maxUses == 0
                                ? 'Used: $usedCount'
                                : 'Used: $usedCount/$maxUses',
                            Icons.people,
                            AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          icon: const Icon(Icons.delete,
                              color: AppColors.error,
                              size: 16),
                          label: const Text('سڕینەوە',
                              style: TextStyle(
                                  color: AppColors.error)),
                          onPressed: () =>
                              doc.reference.delete(),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _infoChip(
      String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label,
              style:
                  TextStyle(color: color, fontSize: 12)),
        ],
      ),
    );
  }
}
