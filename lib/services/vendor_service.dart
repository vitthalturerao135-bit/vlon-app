import 'package:cloud_firestore/cloud_firestore.dart';

// Vendor's view of orders (pilot: one vendor, so no per-vendor filtering).
//
// Status flow:
//   pending -> picked_up -> at_vendor -> ready -> delivered
//
// The vendor only sees orders the delivery boy has already picked up
// (picked_up) plus ones already being processed (at_vendor).
class VendorService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<QuerySnapshot> getVendorOrders() {
    return _db
        .collection('bookings')
        .where('status', whereIn: ['picked_up', 'at_vendor'])
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  // "Mark Received": clothes physically arrived (picked_up -> at_vendor).
  Future<void> markReceived(String bookingId) async {
    await _db.collection('bookings').doc(bookingId).update({
      'status': 'at_vendor',
      'receivedAt': FieldValue.serverTimestamp(),
    });
  }

  // "Mark Ready": processing done, waiting for the delivery boy.
  Future<void> markReady(String bookingId) async {
    await _db.collection('bookings').doc(bookingId).update({
      'status': 'ready',
      'readyAt': FieldValue.serverTimestamp(),
    });
  }
}