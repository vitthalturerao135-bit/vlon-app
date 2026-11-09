import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/screens/bookingsdetails_screen.dart';

String _formatDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${months[d.month - 1]} ${d.day}, ${d.year}';
}

// ---------------------------------------------------------------------------
// Data model — built from a real booking document.
// ---------------------------------------------------------------------------
class PastOrder {
  final String orderId;
  final List<String> items; // e.g. ['Wash & Fold x2', 'Dry Clean x1']
  final String date;
  final double? total;

  const PastOrder({
    required this.orderId,
    required this.items,
    required this.date,
    this.total,
  });

  factory PastOrder.fromDoc(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final rawItems = (data['items'] as List?) ?? const [];
    final items = rawItems.whereType<Map>().map((m) {
      final name = m['name'] ?? 'Item';
      final qty = m['quantity'] ?? 1;
      return '$name x$qty';
    }).toList();

    final ts = data['createdAt'];
    final date = ts is Timestamp ? _formatDate(ts.toDate()) : '';
    final total = (data['totalAmount'] as num?)?.toDouble();

    return PastOrder(
      orderId: doc.id.substring(0, 6).toUpperCase(),
      items: items,
      date: date,
      total: total,
    );
  }
}

class RepeatScreen extends StatelessWidget {
  const RepeatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: uid == null
                  ? _buildEmptyState()
                  : StreamBuilder<QuerySnapshot>(
                      // Only this customer's own bookings, newest first.
                      stream: FirebaseFirestore.instance
                          .collection('bookings')
                          .where('userId', isEqualTo: uid)
                          .orderBy('createdAt', descending: true)
                          .limit(20)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Could not load past orders.\n${snapshot.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: VlonColors.textGray),
                              ),
                            ),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        // Orders still waiting for payment were never
                        // completed, so they are not offered for repeat.
                        final orders = snapshot.data!.docs
                            .where((d) =>
                                (d.data() as Map<String, dynamic>)['status'] !=
                                'awaiting_payment')
                            .map(PastOrder.fromDoc)
                            .toList();

                        if (orders.isEmpty) return _buildEmptyState();

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                          itemCount: orders.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) =>
                              _buildOrderCard(context, orders[index]),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 20, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new,
                size: 18, color: VlonColors.textDark),
          ),
          const SizedBox(width: 4),
          const Text(
            'Repeat an Order',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: VlonColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, PastOrder order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VlonColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    height: 38,
                    width: 38,
                    decoration: BoxDecoration(
                      gradient: VlonColors.primaryGradient,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.receipt_long_outlined,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order #${order.orderId}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: VlonColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.date,
                        style: const TextStyle(
                          fontSize: 11,
                          color: VlonColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (order.total != null)
                Text(
                  '₹${order.total!.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: VlonColors.textDark,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: order.items
                .map((item) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: VlonColors.chipBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: VlonColors.textDark,
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: VlonColors.primaryGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const BookingScreen()),
                    );
                    // TODO: pass order.items into BookingScreen so quantities
                    // are pre-filled instead of starting from scratch.
                  },
                  child: const Center(
                    child: Text(
                      'Book Again',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(
                color: VlonColors.chipBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.history,
                  color: VlonColors.accentPurple, size: 28),
            ),
            const SizedBox(height: 16),
            const Text(
              'No past orders yet',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: VlonColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Once you complete a pickup, you can repeat it here in one tap.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: VlonColors.textGray),
            ),
          ],
        ),
      ),
    );
  }
}