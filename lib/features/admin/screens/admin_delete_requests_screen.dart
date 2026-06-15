import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class AdminDeleteRequestsScreen extends StatefulWidget {
  const AdminDeleteRequestsScreen({super.key});

  @override
  State<AdminDeleteRequestsScreen> createState() => _AdminDeleteRequestsScreenState();
}

class _AdminDeleteRequestsScreenState extends State<AdminDeleteRequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/admin'),
        ),
        title: Text(locale.isKurdish ? 'داواکاریەکانی سڕینەوە' : locale.isArabic ? 'طلبات الحذف' : 'Delete Requests'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: locale.isKurdish ? 'چاوەڕوان' : locale.isArabic ? 'قيد الانتظار' : 'Pending'),
            Tab(text: locale.isKurdish ? 'پەسەندکراو' : locale.isArabic ? 'مقبول' : 'Approved'),
            Tab(text: locale.isKurdish ? 'ڕەتکراو' : locale.isArabic ? 'مرفوض' : 'Rejected'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _RequestsList(status: 'pending', locale: locale),
          _RequestsList(status: 'approved', locale: locale),
          _RequestsList(status: 'rejected', locale: locale),
        ],
      ),
    );
  }
}

class _RequestsList extends StatelessWidget {
  final String status;
  final LocaleProvider locale;

  const _RequestsList({required this.status, required this.locale});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('delete_requests')
          .where('status', isEqualTo: status)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox_outlined, size: 60, color: Colors.grey.shade300),
                const SizedBox(height: 12),
                Text(
                  locale.isKurdish ? 'هیچ داواکارییەک نییە' : locale.isArabic ? 'لا توجد طلبات' : 'No requests',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final requestedAt = (data['requestedAt'] as Timestamp?)?.toDate();

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: status == 'pending'
                      ? Colors.red.shade200
                      : status == 'approved'
                          ? Colors.green.shade200
                          : Colors.grey.shade300,
                ),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status badge + time
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: status == 'pending'
                                ? Colors.orange.shade50
                                : status == 'approved'
                                    ? Colors.green.shade50
                                    : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: status == 'pending'
                                  ? Colors.orange.shade300
                                  : status == 'approved'
                                      ? Colors.green.shade300
                                      : Colors.grey.shade300,
                            ),
                          ),
                          child: Text(
                            status == 'pending'
                                ? (locale.isKurdish ? '⏳ چاوەڕوان' : locale.isArabic ? '⏳ قيد الانتظار' : '⏳ Pending')
                                : status == 'approved'
                                    ? (locale.isKurdish ? '✅ پەسەندکراو' : locale.isArabic ? '✅ مقبول' : '✅ Approved')
                                    : (locale.isKurdish ? '❌ ڕەتکراو' : locale.isArabic ? '❌ مرفوض' : '❌ Rejected'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: status == 'pending'
                                  ? Colors.orange.shade700
                                  : status == 'approved'
                                      ? Colors.green.shade700
                                      : Colors.grey.shade600,
                            ),
                          ),
                        ),
                        if (requestedAt != null)
                          Text(
                            '${requestedAt.day}/${requestedAt.month}/${requestedAt.year}',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Email
                    Row(children: [
                      Icon(Icons.email_outlined, size: 16, color: Colors.grey.shade500),
                      const SizedBox(width: 6),
                      Expanded(child: Text(data['email'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                    ]),
                    const SizedBox(height: 6),

                    // User ID
                    Row(children: [
                      Icon(Icons.fingerprint, size: 16, color: Colors.grey.shade400),
                      const SizedBox(width: 6),
                      Expanded(child: Text(data['userId'] ?? '', style: TextStyle(fontSize: 11, color: Colors.grey.shade500))),
                    ]),
                    const SizedBox(height: 8),

                    // Reason
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            locale.isKurdish ? 'هۆکار:' : locale.isArabic ? 'السبب:' : 'Reason:',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(data['reason'] ?? '', style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),

                    // Actions for pending only
                    if (status == 'pending') ...[
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.check, size: 16),
                            label: Text(locale.isKurdish ? 'پەسەندکردن' : locale.isArabic ? 'قبول' : 'Approve'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              minimumSize: const Size(0, 40),
                              textStyle: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  title: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 40),
                                  content: Text(
                                    locale.isKurdish
                                        ? 'دڵنیایت لە سڕینەوەی هەژماری ${data['email']}؟ ئەم کردارە گەرانەوەی نییە.'
                                        : locale.isArabic
                                            ? 'هل أنت متأكد من حذف حساب ${data['email']}؟ هذا الإجراء لا يمكن التراجع عنه.'
                                            : 'Are you sure you want to delete ${data['email']}\'s account? This cannot be undone.',
                                    textAlign: TextAlign.center,
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: Text(locale.isKurdish ? 'نەخێر' : 'No')),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                      onPressed: () => Navigator.pop(context, true),
                                      child: Text(locale.isKurdish ? 'بەڵێ، بسڕەوە' : locale.isArabic ? 'نعم، احذف' : 'Yes, Delete',
                                          style: const TextStyle(color: Colors.white)),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed == true) {
                                final userId = data['userId'];
                                await FirebaseFirestore.instance.collection('users').doc(userId).delete();
                                await doc.reference.update({
                                  'status': 'approved',
                                  'approvedAt': FieldValue.serverTimestamp(),
                                });
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text(locale.isKurdish ? '✅ هەژمار سڕایەوە' : '✅ Account deleted'),
                                    backgroundColor: Colors.green,
                                  ));
                                }
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.close, size: 16),
                            label: Text(locale.isKurdish ? 'ڕەتکردنەوە' : locale.isArabic ? 'رفض' : 'Reject'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              side: BorderSide(color: Colors.grey.shade400),
                              textStyle: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () async {
                              await doc.reference.update({
                                'status': 'rejected',
                                'rejectedAt': FieldValue.serverTimestamp(),
                              });
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(locale.isKurdish ? 'داواکاری ڕەتکرایەوە' : 'Request rejected'),
                                ));
                              }
                            },
                          ),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
