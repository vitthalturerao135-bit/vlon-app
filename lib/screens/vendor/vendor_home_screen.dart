// lib/screens/vendor/vendor_home_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/services/vendor_service.dart';
import 'package:vlon/widgets/custom_snackbar.dart';
import 'package:vlon/screens/welcome_screen.dart';

// Status flow (matches VendorService / DeliveryService / BookingService):
//   pending -> picked_up -> at_vendor -> ready -> delivered
// The vendor only sees 'picked_up' (new, just arrived) and 'at_vendor'.
Color _statusColor(String status) {
  switch (status) {
    case 'pending':
      return const Color(0xFF3B82F6); // blue
    case 'picked_up':
      return const Color(0xFF8B5CF6); // purple
    case 'at_vendor':
      return const Color(0xFFF59E0B); // amber
    case 'ready':
      return const Color(0xFF14B8A6); // teal
    case 'delivered':
      return const Color(0xFF22C55E); // green
    default:
      return VlonColors.textGray;
  }
}

String _statusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'AWAITING PICKUP';
    case 'picked_up':
      return 'NEW ORDER';
    case 'at_vendor':
      return 'PROCESSING';
    case 'ready':
      return 'READY';
    case 'delivered':
      return 'DELIVERED';
    default:
      return status.replaceAll('_', ' ').toUpperCase();
  }
}

class VendorHomeScreen extends StatefulWidget {
  const VendorHomeScreen({super.key});

  @override
  State<VendorHomeScreen> createState() => _VendorHomeScreenState();
}

class _VendorHomeScreenState extends State<VendorHomeScreen> {
  final VendorService _vendorService = VendorService();
  final Set<String> _updatingIds = {};

  Future<void> _handleAction(String bookingId, String currentStatus) async {
    setState(() => _updatingIds.add(bookingId));
    try {
      if (currentStatus == 'picked_up') {
        await _vendorService.markReceived(bookingId);
      } else if (currentStatus == 'at_vendor') {
        await _vendorService.markReady(bookingId);
      }
    } catch (e) {
      if (!mounted) return;
      CustomSnackbar().showCustomSnackbar(
        context,
        'Failed to update. Please try again',
        bgColor: const Color(0xFFDC2626),
      );
    } finally {
      if (mounted) setState(() => _updatingIds.remove(bookingId));
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      appBar: AppBar(
        backgroundColor: VlonColors.background,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Vendor — Orders',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: VlonColors.textDark,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: VlonColors.textDark),
            tooltip: 'Logout',
            onPressed: _handleLogout,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _vendorService.getVendorOrders(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return _buildEmptyState();
          }

          final newCount = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return (data['status'] as String?) == 'picked_up';
          }).length;
          final processingCount = docs.length - newCount;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Row(
                  children: [
                    _buildSummaryChip(
                      count: newCount,
                      label: 'New',
                      color: _statusColor('picked_up'),
                    ),
                    const SizedBox(width: 10),
                    _buildSummaryChip(
                      count: processingCount,
                      label: 'Processing',
                      color: _statusColor('at_vendor'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return _buildOrderCard(doc.id, data);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryChip({
    required int count,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_outlined, size: 48, color: VlonColors.textGray),
          const SizedBox(height: 12),
          const Text(
            'No orders right now',
            style: TextStyle(fontSize: 15, color: VlonColors.textGray),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(String bookingId, Map<String, dynamic> data) {
    final status = data['status'] as String? ?? 'picked_up';
    final items = (data['items'] as List?) ?? [];
    final isUpdating = _updatingIds.contains(bookingId);
    final pickupAddress = (data['pickupAddress'] as String?) ?? 'No address';
    final totalAmount = data['totalAmount'] ?? 0;
    final statusColor = _statusColor(status);

    final itemsSummary = items
        .map((item) {
          final m = item as Map<String, dynamic>;
          return '${m['name']} x${m['quantity']}';
        })
        .join(', ');

    final String buttonLabel;
    final bool actionable;
    switch (status) {
      case 'picked_up':
        buttonLabel = 'Mark Received';
        actionable = true;
        break;
      case 'at_vendor':
        buttonLabel = 'Mark Ready';
        actionable = true;
        break;
      case 'ready':
        buttonLabel = 'Waiting for Pickup';
        actionable = false;
        break;
      default:
        buttonLabel = 'Delivered';
        actionable = false;
    }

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '#${bookingId.substring(0, 6).toUpperCase()}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: VlonColors.textDark,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(right: 5),
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      _statusLabel(status),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            itemsSummary.isNotEmpty ? itemsSummary : 'Order',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: VlonColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 14, color: VlonColors.textGray),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  pickupAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, color: VlonColors.textGray),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: VlonColors.border),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '₹$totalAmount',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: VlonColors.textDark,
                ),
              ),
              SizedBox(
                height: 38,
                child: ElevatedButton(
                  onPressed: (!actionable || isUpdating)
                      ? null
                      : () => _handleAction(bookingId, status),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: actionable
                        ? VlonColors.accentPurple
                        : VlonColors.textGray.withValues(alpha: 0.3),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: isUpdating
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          buttonLabel,
                          style: TextStyle(
                            color:
                                actionable ? Colors.white : VlonColors.textGray,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}