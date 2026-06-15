import 'package:cloud_firestore/cloud_firestore.dart';

class CouponService {
  static Future<Map<String, dynamic>?> validateCoupon(
      String code, double originalPrice) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('coupons')
          .where('code', isEqualTo: code.toUpperCase().trim())
          .where('isActive', isEqualTo: true)
          .get();

      if (snapshot.docs.isEmpty) {
        return {'error': 'Invalid coupon code'};
      }

      final coupon = snapshot.docs.first.data();
      final docId = snapshot.docs.first.id;

      // Check expiry
      final expiresAt = coupon['expiresAt'];
      if (expiresAt != null) {
        final expiry = (expiresAt as dynamic).toDate() as DateTime;
        if (DateTime.now().isAfter(expiry)) {
          return {'error': 'Coupon has expired'};
        }
      }

      // Check usage limit
      final maxUses = coupon['maxUses'] ?? 0;
      final usedCount = coupon['usedCount'] ?? 0;
      if (maxUses > 0 && usedCount >= maxUses) {
        return {'error': 'Coupon has reached its usage limit'};
      }

      // Calculate discount
      final discountType = coupon['discountType'] ?? 'percentage';
      final discountValue =
          (coupon['discountValue'] ?? 0).toDouble();
      double discountAmount = 0;
      double finalPrice = originalPrice;

      if (discountType == 'percentage') {
        discountAmount = originalPrice * (discountValue / 100);
        finalPrice = originalPrice - discountAmount;
      } else {
        discountAmount = discountValue;
        finalPrice = originalPrice - discountValue;
        if (finalPrice < 0) finalPrice = 0;
      }

      return {
        'success': true,
        'docId': docId,
        'code': code.toUpperCase(),
        'discountType': discountType,
        'discountValue': discountValue,
        'discountAmount': discountAmount,
        'finalPrice': finalPrice,
        'description': coupon['description'] ?? '',
      };
    } catch (e) {
      return {'error': 'Error validating coupon: $e'};
    }
  }

  static Future<void> useCoupon(String docId) async {
    await FirebaseFirestore.instance
        .collection('coupons')
        .doc(docId)
        .update({
      'usedCount': FieldValue.increment(1),
    });
  }
}
