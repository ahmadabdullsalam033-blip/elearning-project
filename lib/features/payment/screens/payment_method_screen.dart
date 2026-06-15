import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fastpay_merchant/fastpay_flutter_sdk.dart';
import 'package:fastpay_merchant/models/fastpay_payment_request.dart';
import 'package:fastpay_merchant/models/fastpay_payment_response.dart';
import 'package:fib_online_payment/fib_online_payment.dart';
import 'package:fib_online_payment/src/models/payment_request.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/localization/locale_provider.dart';

class PaymentMethodScreen extends StatefulWidget {
  final String courseId;
  final double price;
  final String courseTitle;

  const PaymentMethodScreen({
    super.key,
    required this.courseId,
    required this.price,
    required this.courseTitle,
  });

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  bool _isLoading = false;
  String? _selectedMethod;

  // TODO: Replace with real credentials
  static const String _fastpayStoreId = 'YOUR_FASTPAY_STORE_ID';
  static const String _fastpayStorePassword = 'YOUR_FASTPAY_STORE_PASSWORD';
  static const String _fibClientId = 'YOUR_FIB_CLIENT_ID';
  static const String _fibClientSecret = 'YOUR_FIB_CLIENT_SECRET';

  Future<void> _enrollUser(String method) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('enrollments')
        .doc(user.uid)
        .collection('courses')
        .doc(widget.courseId)
        .set({
      'enrolledAt': FieldValue.serverTimestamp(),
      'completedLessons': [],
      'progress': 0,
      'paidAmount': widget.price,
      'paymentMethod': method,
    });
    await FirebaseFirestore.instance
        .collection('courses')
        .doc(widget.courseId)
        .update({'totalStudents': FieldValue.increment(1)});
    await FirebaseFirestore.instance.collection('payments').add({
      'userId': FirebaseAuth.instance.currentUser?.uid,
      'courseId': widget.courseId,
      'amount': widget.price,
      'status': 'success',
      'paymentMethod': method,
      'paidAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _payWithFastPay() async {
    setState(() { _isLoading = true; _selectedMethod = 'fastpay'; });
    try {
      final orderId = 'SHKAR-${DateTime.now().millisecondsSinceEpoch}';
      FastpayFlutterSdk.instance.fastpayPaymentRequest = FastpayPaymentRequest(
        _fastpayStoreId,
        _fastpayStorePassword,
        widget.price.toStringAsFixed(0),
        orderId,
        'shkar://fastpay-callback',
        'shkar://fastpay-callback',
        false,
        (SDKStatus status, String message, {FastpayPaymentResponse? result}) async {
          if (status == SDKStatus.SUCCESS) {
            await _enrollUser('fastpay');
            if (mounted) _showSuccess();
          } else if (status == SDKStatus.FAILED) {
            if (mounted) _showError(message);
          }
        },
      );
      FastpayFlutterSdk.instance.context = context;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SdkInitializeScreen()),
      );
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _payWithFib() async {
    setState(() { _isLoading = true; _selectedMethod = 'fib'; });
    try {
      final fibPayment = FibPayment(
        clientId: _fibClientId,
        clientSecret: _fibClientSecret,
        environment: 'stage',
      );
      final token = await fibPayment.authenticate();
      final payment = await fibPayment.createPayment(
        PaymentRequest(
          amount: widget.price.toStringAsFixed(0),
          description: widget.courseTitle,
          statusCallbackUrl: 'https://shkar-35e4e.web.app/fib-callback',
        ),
        token,
      );
      if (mounted) _showFibDialog(fibPayment, token, payment);
    } catch (e) {
      _showError(e.toString());
      setState(() => _isLoading = false);
    }
  }

  void _showFibDialog(FibPayment fibPayment, dynamic token, dynamic payment) {
    final locale = context.read<LocaleProvider>();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          locale.isKurdish ? 'پارەدان بە FIB' : locale.isArabic ? 'الدفع عبر FIB' : 'Pay with FIB',
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              locale.isKurdish ? 'کۆدی پارەدان:' : locale.isArabic ? 'كود الدفع:' : 'Payment Code:',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                payment.readableCode ?? '',
                style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold,
                  letterSpacing: 4, color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              locale.isKurdish ? 'ئەپی FIB کەی بکەوە و ئەم کۆدە بنووسە' : locale.isArabic ? 'افتح تطبيق FIB وأدخل هذا الرمز' : 'Open FIB app and enter this code',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                try {
                  final status = await fibPayment.checkPaymentStatus(payment.paymentId, token);
                  if (status.status == 'PAID') {
                    await _enrollUser('fib');
                    if (mounted) {
                      Navigator.pop(context);
                      _showSuccess();
                    }
                  } else {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(locale.isKurdish ? 'هێشتا پارەدان نەکراوە' : 'Payment not confirmed yet')),
                      );
                    }
                  }
                } catch (e) {
                  if (mounted) _showError(e.toString());
                }
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
                backgroundColor: AppColors.success,
              ),
              child: Text(locale.isKurdish ? 'پارەدانم کرد' : locale.isArabic ? 'لقد دفعت' : 'I Paid'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() => _isLoading = false);
              },
              child: Text(locale.isKurdish ? 'پاشگەزبوون' : locale.isArabic ? 'إلغاء' : 'Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccess() {
    final locale = context.read<LocaleProvider>();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: AppColors.success, size: 80),
            const SizedBox(height: 16),
            Text(
              locale.isKurdish ? 'پارەدان سەرکەوتوو بوو!' : locale.isArabic ? 'تمت عملية الدفع بنجاح!' : 'Payment Successful!',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              locale.isKurdish ? 'تۆمارت کرا لە ${widget.courseTitle}' : locale.isArabic ? 'تم تسجيلك في ${widget.courseTitle}' : 'Enrolled in ${widget.courseTitle}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: Text(locale.isKurdish ? 'دەستبکە بە فێربوون' : locale.isArabic ? 'ابدأ التعلم' : 'Start Learning'),
              onPressed: () {
                Navigator.pop(context);
                context.go('/lesson/${widget.courseId}-lesson-0');
              },
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
            ),
          ],
        ),
      ),
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/course/${widget.courseId}'),
        ),
        title: Text(locale.isKurdish ? 'شێوازی پارەدان' : locale.isArabic ? 'طريقة الدفع' : 'Payment Method'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.play_circle, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.courseTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          locale.isKurdish ? '${widget.price.toInt()} دیناری عێراقی' : locale.isArabic ? '${widget.price.toInt()} دینار العراقي' : '${widget.price.toInt()} IQD',
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              locale.isKurdish ? 'شێوازی پارەدان هەڵبژێرە' : locale.isArabic ? 'اختر طريقة الدفع' : 'Choose Payment Method',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _PaymentOption(
              icon: Icons.bolt,
              name: 'FastPay',
              description: locale.isKurdish ? 'پارەدان بە جووڵەکەی FastPay' : locale.isArabic ? 'ادفع بمحفظة FastPay' : 'Pay with FastPay wallet',
              color: const Color(0xFF00A651),
              isLoading: _isLoading && _selectedMethod == 'fastpay',
              onTap: _isLoading ? null : _payWithFastPay,
            ),
            const SizedBox(height: 12),
            _PaymentOption(
              icon: Icons.account_balance,
              name: 'FIB',
              description: locale.isKurdish ? 'پارەدان بە بانکی عێراقی یەکەم' : locale.isArabic ? 'ادفع عبر بنك FIB' : 'Pay with First Iraqi Bank',
              color: const Color(0xFF0D1B6E),
              isLoading: _isLoading && _selectedMethod == 'fib',
              onTap: _isLoading ? null : _payWithFib,
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.success.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock, color: AppColors.success, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      locale.isKurdish ? 'پارەدانەکەت بە شفرەکردنی SSL دەپارێزرێت' : locale.isArabic ? 'دفعتك محمية بتشفير SSL' : 'Your payment is secured with SSL encryption',
                      style: const TextStyle(color: AppColors.success, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final IconData icon;
  final String name;
  final String description;
  final Color color;
  final bool isLoading;
  final VoidCallback? onTap;

  const _PaymentOption({
    required this.icon, required this.name, required this.description,
    required this.color, required this.isLoading, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
          boxShadow: [BoxShadow(color: color.withOpacity(0.08), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
                  Text(description, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
            isLoading
                ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: color, strokeWidth: 2))
                : Icon(Icons.arrow_forward_ios, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}
