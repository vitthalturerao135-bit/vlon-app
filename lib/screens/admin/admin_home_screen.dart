import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vlon/screens/welcome_screen.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/widgets/custom_snackbar.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  // Must match _stepIndexForStatus() in order_tracking_screen.dart.
  // 'awaiting_payment' is driven by the payment flow, so it is not
  // selectable here.
  static const List<String> _statuses = [
    'pending',
    'picked_up',
    'at_vendor',
    'ready',
    'delivered',
  ];

  // Labels match the customer-facing timeline titles.
  static const Map<String, String> _labels = {
    'awaiting_payment': 'Awaiting payment',
    'pending': 'Pickup scheduled',
    'picked_up': 'Picked up',
    'at_vendor': 'At laundry',
    'ready': 'Ready for delivery',
    'delivered': 'Delivered',
  };

  String _pretty(String s) => _labels[s] ?? s.replaceAll('_', ' ');

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await FirebaseAuth.instance.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _updateStatus(
      BuildContext context, String bookingId, String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .update({'status': newStatus});
      if (!context.mounted) return;
      CustomSnackbar().showCustomSnackbar(
        context,
        'Status updated to ${_pretty(newStatus)}',
        bgColor: const Color(0xFF16A34A),
      );
    } catch (e) {
      if (!context.mounted) return;
      CustomSnackbar().showCustomSnackbar(
        context,
        'Update failed. Try again',
        bgColor: const Color(0xFFDC2626),
      );
    }
  }

  void _showStatusSheet(
      BuildContext context, String bookingId, String currentStatus) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VlonColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 14),
              const Text(
                'Update order status',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: VlonColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              ..._statuses.map((s) {
                final isCurrent = s == currentStatus;
                return ListTile(
                  dense: true,
                  title: Text(
                    _pretty(s),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight:
                          isCurrent ? FontWeight.w700 : FontWeight.w500,
                      color: isCurrent
                          ? VlonColors.accentPurple
                          : VlonColors.textDark,
                    ),
                  ),
                  trailing: isCurrent
                      ? const Icon(Icons.check,
                          size: 18, color: VlonColors.accentPurple)
                      : null,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    if (!isCurrent) {
                      _updateStatus(context, bookingId, s);
                    }
                  },
                );
              }),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      appBar: AppBar(
        backgroundColor: VlonColors.background,
        elevation: 0,
        title: const Text(
          'Admin — All Orders',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: VlonColors.textDark,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded,
                size: 20, color: VlonColors.textDark),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No orders yet'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final bookingId = docs[index].id;
              final status = (data['status'] as String?) ?? 'pending';
              final paymentMethod =
                  (data['paymentMethod'] as String?) ?? 'COD';
              final paymentStatus =
                  (data['paymentStatus'] as String?) ?? 'pending';
              final totalAmount = data['totalAmount'] ?? 0;
              final pickupAddress =
                  (data['pickupAddress'] as String?) ?? 'No address';

              return GestureDetector(
                onTap: () => _showStatusSheet(context, bookingId, status),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: VlonColors.cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: VlonColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '#${bookingId.substring(0, 6)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: VlonColors.textDark,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: VlonColors.chipBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _pretty(status),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: VlonColors.accentPurple,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pickupAddress,
                        style: const TextStyle(
                            fontSize: 12, color: VlonColors.textGray),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '₹$totalAmount • $paymentMethod ($paymentStatus)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: VlonColors.textDark,
                            ),
                          ),
                          const Text(
                            'Tap to update',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: VlonColors.textGray,
                            ),
                          ),
                        ],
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
}