// lib/screens/delivery/delivery_home_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/services/delivery_service.dart';
import 'package:vlon/widgets/custom_snackbar.dart';
import 'package:vlon/screens/welcome_screen.dart';

class DeliveryHomeScreen extends StatefulWidget {
  const DeliveryHomeScreen({super.key});

  @override
  State<DeliveryHomeScreen> createState() => _DeliveryHomeScreenState();
}

class _DeliveryHomeScreenState extends State<DeliveryHomeScreen> {
  final DeliveryService _service = DeliveryService();
  final Set<String> _updatingIds = {};

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child:
                  const Text('Logout', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  // COD order that still needs cash collected at delivery.
  bool _needsCash(Map<String, dynamic> data) {
    final method = (data['paymentMethod'] as String?) ?? 'COD';
    final payStatus = (data['paymentStatus'] as String?) ?? 'pending';
    return method == 'COD' && payStatus != 'paid';
  }

  Future<void> _act(String id, Map<String, dynamic> data) async {
    final status = data['status'] as String? ?? 'pending';
    final needsCash = _needsCash(data);

    // COD: delivery boy must confirm that cash was received.
    // ONLINE: already paid, no question.
    if (status == 'ready' && needsCash) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Cash received?'),
          content: Text('Collect ₹${data['totalAmount'] ?? 0} in cash.\n'
              'Did you receive the full amount?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('No')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Yes, received')),
          ],
        ),
      );
      if (ok != true) return; // no cash -> no delivery
    }

    setState(() => _updatingIds.add(id));
    try {
      if (status == 'pending') {
        await _service.markPickedUp(id);
      } else if (status == 'ready') {
        await _service.markDelivered(id, collectedCod: needsCash);
      }
    } catch (e) {
      if (!mounted) return;
      CustomSnackbar().showCustomSnackbar(
        context,
        'Failed to update. Please try again',
        bgColor: const Color(0xFFDC2626),
      );
    } finally {
      if (mounted) setState(() => _updatingIds.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: VlonColors.background,
        appBar: AppBar(
          backgroundColor: VlonColors.background,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: const Text('Delivery — Tasks',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: VlonColors.textDark)),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_rounded,
                  color: VlonColors.textDark),
              tooltip: 'Logout',
              onPressed: _logout,
            ),
            const SizedBox(width: 6),
          ],
          bottom: const TabBar(
            labelColor: VlonColors.accentPurple,
            unselectedLabelColor: VlonColors.textGray,
            indicatorColor: VlonColors.accentPurple,
            tabs: [Tab(text: 'Pickups'), Tab(text: 'Deliveries')],
          ),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: _service.getDeliveryTasks(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('Error: ${snapshot.error}',
                      style: const TextStyle(fontSize: 12, color: Colors.red)),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snapshot.data?.docs ?? [];
            final pickups = docs
                .where((d) =>
                    (d.data() as Map<String, dynamic>)['status'] == 'pending')
                .toList();
            final deliveries = docs
                .where((d) =>
                    (d.data() as Map<String, dynamic>)['status'] == 'ready')
                .toList();

            return TabBarView(children: [
              _taskList(pickups, 'Mark Picked Up', 'No pickups pending'),
              _taskList(deliveries, 'Mark Delivered', 'No deliveries pending'),
            ]);
          },
        ),
      ),
    );
  }

  Widget _taskList(
      List<QueryDocumentSnapshot> docs, String buttonLabel, String emptyText) {
    if (docs.isEmpty) {
      return Center(
          child: Text(emptyText,
              style: const TextStyle(color: VlonColors.textGray)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: docs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final id = docs[i].id;
        final data = docs[i].data() as Map<String, dynamic>;
        final needsCash = _needsCash(data);
        final isReady = data['status'] == 'ready';
        final updating = _updatingIds.contains(id);
        final pickupDate = data['pickupDate'] as String?;
        final pickupSlot = data['pickupSlot'] as String?;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: VlonColors.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: VlonColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('#${id.substring(0, 6).toUpperCase()}',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: VlonColors.textDark)),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 14, color: VlonColors.textGray),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      (data[isReady ? 'deliveryAddress' : 'pickupAddress']
                              as String?) ??
                          'No address',
                      style: const TextStyle(
                          fontSize: 12, color: VlonColors.textGray),
                    ),
                  ),
                ],
              ),
              if (!isReady && pickupDate != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.schedule,
                        size: 14, color: VlonColors.textGray),
                    const SizedBox(width: 4),
                    Text(
                      '$pickupDate${pickupSlot != null ? ' · $pickupSlot' : ''}',
                      style: const TextStyle(
                          fontSize: 12, color: VlonColors.textGray),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Divider(height: 1, color: VlonColors.border),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('₹${data['totalAmount'] ?? 0}',
                          style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: VlonColors.textDark)),
                      if (isReady && needsCash)
                        const Text('COD — collect cash',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFF59E0B)))
                      else if (isReady)
                        const Text('Paid online ✓ — just deliver',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF22C55E))),
                    ],
                  ),
                  SizedBox(
                    height: 38,
                    child: ElevatedButton(
                      onPressed: updating ? null : () => _act(id, data),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VlonColors.accentPurple,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: updating
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : Text(buttonLabel,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}