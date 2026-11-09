import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/screens/order_tracking_screen.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: VlonColors.background,
      appBar: AppBar(
        backgroundColor: VlonColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: VlonColors.textDark),
        title: const Text(
          'My Orders',
          style: TextStyle(
            color: VlonColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: uid == null
          ? const Center(child: Text('Please log in to view orders'))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('bookings')
                  .where('userId', isEqualTo: uid)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No orders yet',
                      style: TextStyle(color: VlonColors.textGray),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final bookingId = docs[index].id;
                    final data = docs[index].data() as Map<String, dynamic>;
                    final status = data['status'] as String? ?? 'pending';
                    final amount = (data['totalAmount'] as num?)?.toDouble();
                    final awaitingPayment = status == 'awaiting_payment';
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                OrderTrackingScreen(bookingId: bookingId),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: VlonColors.cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: awaitingPayment
                                ? const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.5)
                                : VlonColors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Order #${bookingId.substring(0, 6).toUpperCase()}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: VlonColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _statusLabel(status),
                                  style: TextStyle(
                                    color: _statusColor(status),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.5,
                                  ),
                                ),
                                if (awaitingPayment) ...[
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Tap to complete payment',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: VlonColors.textGray,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (amount != null)
                              Text(
                                '₹${amount.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: VlonColors.textDark,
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

  String _statusLabel(String status) {
    switch (status) {
      case 'awaiting_payment':
        return 'Payment pending';
      case 'pending':
        return 'Pickup scheduled';
      case 'picked_up':
        return 'Picked up';
      case 'at_vendor':
        return 'At laundry';
      case 'ready':
        return 'Ready for delivery';
      case 'delivered':
        return 'Delivered';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'delivered':
        return Colors.green;
      case 'ready':
        return VlonColors.accentPurple;
      case 'awaiting_payment':
        return const Color(0xFFDC2626);
      default:
        return Colors.orange;
    }
  }
}