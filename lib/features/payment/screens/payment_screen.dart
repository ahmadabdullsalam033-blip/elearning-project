import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:fastpay_merchant/fastpay_flutter_sdk.dart';
import 'package:fastpay_merchant/models/fastpay_payment_response.dart';
import 'package:fastpay_merchant/models/fastpay_payment_request.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../coupon/coupon_service.dart';

class PaymentScreen extends StatefulWidget {
  final String courseId;
  final double price;
  final String courseTitle;

  const PaymentScreen({
    super.key,
    required this.courseId,
    required this.price,
    required this.courseTitle,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _couponController = TextEditingController();
  bool _isCouponLoading = false;
  bool _isLoading = false;
  Map<String, dynamic>? _appliedCoupon;
  double _finalPrice = 0;
  String? _selectedMethod;

  @override
  void initState() {
    super.initState();
    _finalPrice = widget.price;
  }

  Future<void> _applyCoupon() async {
    if (_couponController.text.isEmpty) return;
    setState(() => _isCouponLoading = true);
    try {
      final result = await CouponService.validateCoupon(_couponController.text, widget.price);
      if (result == null) return;
      if (result['error'] != null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['error']), backgroundColor: AppColors.error));
        return;
      }
      setState(() { _appliedCoupon = result; _finalPrice = result['finalPrice']; });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ کووپۆن جێبەجێ کرا!'), backgroundColor: AppColors.success));
    } finally {
      if (mounted) setState(() => _isCouponLoading = false);
    }
  }

  Future<void> _completeEnrollment() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance.collection('enrollments')
        .doc(user.uid + '_' + widget.courseId)
        .set({'userId': user.uid, 'courseId': widget.courseId, 'enrolledAt': FieldValue.serverTimestamp()});
    await FirebaseFirestore.instance.collection('courses').doc(widget.courseId).update({'totalStudents': FieldValue.increment(1)});
    await FirebaseFirestore.instance.collection('payments').add({
      'userId': user.uid, 'courseId': widget.courseId,
      'amount': _finalPrice, 'method': _selectedMethod,
      'couponCode': _appliedCoupon?['code'],
      'status': 'success', 'paidAt': FieldValue.serverTimestamp(),
    });
    if (_appliedCoupon != null) await CouponService.useCoupon(_appliedCoupon!['docId']);
  }

  void _showSuccess() {
    final locale = context.read<LocaleProvider>();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
            child: Icon(Icons.check_circle_rounded, color: Colors.green, size: 50),
          ),
          const SizedBox(height: 16),
          Text(locale.isKurdish ? 'پارەدان سەرکەوتوو!' : locale.isArabic ? 'تمت الدفع بنجاح!' : 'Payment Successful!',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(locale.isKurdish ? 'تۆمارت کرا' : locale.isArabic ? 'تم تسجيلك' : 'You are now enrolled!',
            style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(locale.isKurdish ? 'دەستبکە بە فێربوون' : locale.isArabic ? 'ابدأ التعلم' : 'Start Learning'),
              onPressed: () { Navigator.pop(context); context.go('/course/' + widget.courseId); },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            )),
        ]),
      ),
    );
  }

  Future<void> _payWithFastPay() async {
    setState(() => _isLoading = true);
    try {
      final orderId = widget.courseId + '_' + DateTime.now().millisecondsSinceEpoch.toString();
      FastpayFlutterSdk.instance.fastpayPaymentRequest = FastpayPaymentRequest(
        'YOUR_STORE_ID',
        'YOUR_STORE_PASSWORD',
        _finalPrice.toInt().toString(),
        orderId,
        'shkar://payment/success',
        'shkar://payment/success',
        false,
        (SDKStatus status, String message, {FastpayPaymentResponse? result}) async {
          if (status == SDKStatus.SUCCESS) {
            await _completeEnrollment();
            if (mounted) _showSuccess();
          } else if (status == SDKStatus.FAILED || status == SDKStatus.CANCEL) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('پارەدان هەڵوەشایەوە: ' + message), backgroundColor: Colors.red));
          }
          setState(() => _isLoading = false);
        },
      );
      FastpayFlutterSdk.instance.context = context;
      Navigator.push(context, MaterialPageRoute(builder: (_) => const SdkInitializeScreen()));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('هەڵە: ' + e.toString()), backgroundColor: Colors.red));
      setState(() => _isLoading = false);
    }
  }

  Future<void> _payWithFIB() async {
    setState(() => _isLoading = true);
    try {
      // FIB - simulate for now, add real API later
      await Future.delayed(const Duration(seconds: 2));
      await _completeEnrollment();
      if (mounted) _showSuccess();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('هەڵە: ' + e.toString()), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(locale.isKurdish ? 'پارەدان' : locale.isArabic ? 'الدفع' : 'Payment',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF000D6B))),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF000D6B)),
          onPressed: () => context.go('/course/' + widget.courseId),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Order summary card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
            ),
            child: Column(children: [
              Row(children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(color: const Color(0xFF0061AF), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.play_circle_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.courseTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(locale.isKurdish ? 'دەستگەیشتن بە تەواوی کۆرس' : locale.isArabic ? 'وصول كامل للدورة' : 'Full course access',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                ])),
              ]),
              const Divider(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(locale.isKurdish ? 'کۆی گشتی' : locale.isArabic ? 'المجموع' : 'Total',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  locale.isKurdish ? _finalPrice.toInt().toString() + ' دیناری عێراقی'
                    : locale.isArabic ? _finalPrice.toInt().toString() + ' دینار عراقي'
                    : _finalPrice.toInt().toString() + ' IQD',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF0061AF))),
              ]),
            ]),
          ),
          const SizedBox(height: 16),

          // Coupon
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(locale.isKurdish ? '🏷️ کۆدی داشکاندن' : locale.isArabic ? '🏷️ كود الخصم' : '🏷️ Discount Code',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: locale.isKurdish ? 'کۆد بنووسە...' : locale.isArabic ? 'أدخل الكود...' : 'Enter code...',
                    prefixIcon: const Icon(Icons.local_offer_rounded, color: Color(0xFF0061AF)),
                    filled: true, fillColor: const Color(0xFFF5F7FA),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    suffixIcon: _appliedCoupon != null ? const Icon(Icons.check_circle, color: Colors.green) : null,
                  ),
                )),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _isCouponLoading ? null : _applyCoupon,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0061AF),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: _isCouponLoading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(locale.isKurdish ? 'جێبەجێبکە' : locale.isArabic ? 'تطبيق' : 'Apply',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 20),

          // Payment method title
          Text(locale.isKurdish ? 'شێوازی پارەدان هەڵبژێرە' : locale.isArabic ? 'اختر طريقة الدفع' : 'Choose Payment Method',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF000D6B))),
          const SizedBox(height: 12),

          // FIB Card
          GestureDetector(
            onTap: () => setState(() => _selectedMethod = 'fib'),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selectedMethod == 'fib' ? const Color(0xFF0061AF) : Colors.transparent,
                  width: 2),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10)],
              ),
              child: Row(children: [
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset('assets/images/fib.png', fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('First Iraqi Bank', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(locale.isKurdish ? 'پارەدان بە ئەکاونتی FIB' : locale.isArabic ? 'الدفع عبر حساب FIB' : 'Pay via FIB account',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                ])),
                Container(
                  width: 22, height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _selectedMethod == 'fib' ? const Color(0xFF0061AF) : Colors.grey.shade300, width: 2),
                    color: _selectedMethod == 'fib' ? const Color(0xFF0061AF) : Colors.transparent,
                  ),
                  child: _selectedMethod == 'fib' ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
                ),
              ]),
            ),
          ),

          // FastPay Card
          GestureDetector(
            onTap: () => setState(() => _selectedMethod = 'fastpay'),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selectedMethod == 'fastpay' ? const Color(0xFF0061AF) : Colors.transparent,
                  width: 2),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10)],
              ),
              child: Row(children: [
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset('assets/images/fastpay.png', fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('FastPay', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(locale.isKurdish ? 'پارەدان بە FastPay' : locale.isArabic ? 'الدفع عبر FastPay' : 'Pay via FastPay wallet',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                ])),
                Container(
                  width: 22, height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _selectedMethod == 'fastpay' ? const Color(0xFF0061AF) : Colors.grey.shade300, width: 2),
                    color: _selectedMethod == 'fastpay' ? const Color(0xFF0061AF) : Colors.transparent,
                  ),
                  child: _selectedMethod == 'fastpay' ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
                ),
              ]),
            ),
          ),

          // Pay button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _selectedMethod == null || _isLoading ? null : () {
                if (_selectedMethod == 'fib') _payWithFIB();
                else if (_selectedMethod == 'fastpay') _payWithFastPay();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0061AF),
                disabledBackgroundColor: Colors.grey.shade300,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _isLoading
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.lock_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      _selectedMethod == null
                        ? (locale.isKurdish ? 'شێوازی پارەدان هەڵبژێرە' : locale.isArabic ? 'اختر طريقة الدفع' : 'Select payment method')
                        : (locale.isKurdish ? 'پارەبدە ' + _finalPrice.toInt().toString() + ' IQD'
                          : locale.isArabic ? 'ادفع ' + _finalPrice.toInt().toString() + ' IQD'
                          : 'Pay ' + _finalPrice.toInt().toString() + ' IQD'),
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ]),
            ),
          ),
          const SizedBox(height: 12),

          // Security note
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.lock_rounded, size: 14, color: Colors.grey.shade400),
            const SizedBox(width: 4),
            Text(locale.isKurdish ? 'پارەدانەکەت پارێزراوە' : locale.isArabic ? 'دفعتك آمنة' : 'Your payment is secured',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
          ]),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}
