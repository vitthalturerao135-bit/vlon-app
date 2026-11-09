import 'package:cloud_firestore/cloud_firestore.dart';

// Delivery boy's view.
//   Pickup   : status 'pending' -> 'picked_up'
//   Delivery : status 'ready'   -> 'delivered'
//
// COD    : delivery boy confirms the cash was collected -> paymentStatus 'paid'
// ONLINE : already paid via Razorpay, delivery boy only delivers.
class DeliveryService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 'awaiting_payment' orders are never included, so unpaid online orders
  // are never picked up.
  Stream<QuerySnapshot> getDeliveryTasks() {
    return _db
        .collection('bookings')
        .where('status', whereIn: ['pending', 'ready'])
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Future<void> markPickedUp(String bookingId) async {
    await _db.collection('bookings').doc(bookingId).update({
      'status': 'picked_up',
      'pickedUpAt': FieldValue.serverTimestamp(),
    });
  }

  // [collectedCod] must be true only for COD orders whose cash was just
  // collected. For ONLINE (already paid) orders pass false.
  Future<void> markDelivered(String bookingId,
      {required bool collectedCod}) async {
    final update = <String, dynamic>{
      'status': 'delivered',
      'deliveredAt': FieldValue.serverTimestamp(),
    };
    if (collectedCod) {
      update['paymentStatus'] = 'paid';
      update['paidAt'] = FieldValue.serverTimestamp();
    }
    await _db.collection('bookings').doc(bookingId).update(update);
  }
}