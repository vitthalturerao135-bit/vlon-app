import 'package:cloud_firestore/cloud_firestore.dart';

// Status flow:
//   ONLINE: awaiting_payment -> pending -> picked_up -> at_vendor -> ready -> delivered
//   COD   :                     pending -> picked_up -> at_vendor -> ready -> delivered
//
// paymentMethod : 'COD' | 'ONLINE'
// paymentStatus : 'pending' | 'paid' | 'failed'
class BookingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Create a new booking.
  // COD    -> status 'pending'          (delivery boy sees it immediately)
  // ONLINE -> status 'awaiting_payment' (becomes 'pending' once paid)
  Future<String> createBooking({
    required String userId,
    required String pickupAddress,
    required String deliveryAddress,
    required int totalAmount,
    required List<Map<String, dynamic>> items,
    required String pickupDate, // 'yyyy-MM-dd'
    required String pickupSlot, // 'Morning 8–11 AM'
    String paymentMethod = 'COD',
  }) async {
    final isOnline = paymentMethod == 'ONLINE';

    final docRef = await _db.collection('bookings').add({
      'userId': userId,
      'status': isOnline ? 'awaiting_payment' : 'pending',
      'pickupAddress': pickupAddress,
      'deliveryAddress': deliveryAddress,
      'pickupDate': pickupDate,
      'pickupSlot': pickupSlot,
      'totalAmount': totalAmount,
      'items': items,
      'paymentMethod': paymentMethod,
      'paymentStatus': 'pending',
      // Only meaningful for COD: has the delivery boy handed the cash to admin?
      'cashDepositedToAdmin': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  // Used when the customer retries checkout on an existing unpaid booking
  // (changed items / date / payment method). Avoids duplicate bookings.
  Future<void> updateUnpaidBooking({
    required String bookingId,
    required String pickupAddress,
    required String deliveryAddress,
    required int totalAmount,
    required List<Map<String, dynamic>> items,
    required String pickupDate,
    required String pickupSlot,
    required String paymentMethod,
  }) async {
    final isOnline = paymentMethod == 'ONLINE';
    await _db.collection('bookings').doc(bookingId).update({
      'status': isOnline ? 'awaiting_payment' : 'pending',
      'pickupAddress': pickupAddress,
      'deliveryAddress': deliveryAddress,
      'pickupDate': pickupDate,
      'pickupSlot': pickupSlot,
      'totalAmount': totalAmount,
      'items': items,
      'paymentMethod': paymentMethod,
      'paymentStatus': 'pending',
    });
  }

  Stream<QuerySnapshot> getUserBookings(String userId) {
    return _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<Map<String, dynamic>?> getBookingById(String bookingId) async {
    final doc = await _db.collection('bookings').doc(bookingId).get();
    return doc.exists ? doc.data() : null;
  }

  // Live updates for the tracking screen.
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchBooking(
      String bookingId) {
    return _db.collection('bookings').doc(bookingId).snapshots();
  }

  Future<void> updateBookingStatus(String bookingId, String newStatus) async {
    await _db.collection('bookings').doc(bookingId).update({
      'status': newStatus,
      'statusUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  // COD: delivery boy collected the cash.
  Future<void> markPaymentCollected(String bookingId) async {
    await _db.collection('bookings').doc(bookingId).update({
      'paymentStatus': 'paid',
      'paidAt': FieldValue.serverTimestamp(),
    });
  }

  // ONLINE: Razorpay succeeded. Payment + status change together.
  Future<void> markOnlinePaid(
      String bookingId, String razorpayPaymentId) async {
    await _db.collection('bookings').doc(bookingId).update({
      'status': 'pending',
      'paymentStatus': 'paid',
      'razorpayPaymentId': razorpayPaymentId,
      'paidAt': FieldValue.serverTimestamp(),
    });
  }

  // ONLINE: payment failed / customer closed the sheet.
  // Status stays 'awaiting_payment' so the customer can retry.
  Future<void> markOnlineFailed(String bookingId) async {
    await _db.collection('bookings').doc(bookingId).update({
      'paymentStatus': 'failed',
    });
  }

  // Admin: cash from this COD order has been handed over by the delivery boy.
  Future<void> markCashDeposited(String bookingId, bool deposited) async {
    await _db.collection('bookings').doc(bookingId).update({
      'cashDepositedToAdmin': deposited,
      'cashDepositedAt': deposited ? FieldValue.serverTimestamp() : null,
    });
  }
}