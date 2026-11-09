import 'package:flutter/material.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/screens/order_tracking_screen.dart';
import 'package:vlon/screens/home_screen.dart';

// ---------------------------------------------------------------------------
// Data passed into this screen once a real booking flow exists. For now
// it has sensible defaults so the screen can be previewed/tested standalone.
// ---------------------------------------------------------------------------
class OrderConfirmationScreen extends StatelessWidget {
  // Real Firestore booking id, if this screen was reached from an actual
  // checkout (see bookingsdetails_screen.dart). Passed through to
  // OrderTrackingScreen so "Track Order" shows this exact booking's live
  // status instead of demo data.
  final String? bookingId;

  final String orderId;
  final String pickupDate;
  final String pickupTime;
  final String address;
  final int itemCount;
  final String estimatedDelivery;

  const OrderConfirmationScreen({
    super.key,
    this.bookingId,
    this.orderId = 'VL1102',
    this.pickupDate = 'Today',
    this.pickupTime = '8–11 AM',
    this.address = '22 Bluewater St, Pune',
    this.itemCount = 4,
    this.estimatedDelivery = 'Tomorrow, by 6 PM',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      _buildSuccessBadge(),
                      const SizedBox(height: 22),
                      const Text(
                        'Pickup Scheduled!',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: VlonColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "We've notified our team — your laundry\nwill be picked up right on time.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: VlonColors.textGray,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildEstimatedDeliveryChip(),
                      const SizedBox(height: 24),
                      _buildNextStepsTimeline(),
                      const SizedBox(height: 22),
                      _buildOrderSummaryCard(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildActionButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  Widget _buildSuccessBadge() {
    return SizedBox(
      height: 150,
      width: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft outer glow rings — decorative, gives the badge depth
          // without needing an actual animation.
          Container(
            height: 130,
            width: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: VlonColors.gradientTop.withValues(alpha: 0.08),
            ),
          ),
          Container(
            height: 98,
            width: 98,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: VlonColors.gradientTop.withValues(alpha: 0.12),
            ),
          ),
          Container(
            height: 74,
            width: 74,
            decoration: BoxDecoration(
              gradient: VlonColors.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: VlonColors.gradientTop.withValues(alpha: 0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded,
                color: Colors.white, size: 36),
          ),
          // Scattered confetti dots — purely decorative celebration accents.
          Positioned(top: 6, left: 18, child: _confettiDot(7, VlonColors.accentPurple)),
          Positioned(top: 22, right: 8, child: _confettiDot(5, VlonColors.gradientBottom)),
          Positioned(bottom: 14, left: 4, child: _confettiDot(6, VlonColors.gradientBottom)),
          Positioned(bottom: 2, right: 22, child: _confettiDot(8, VlonColors.accentPurple)),
          Positioned(top: 44, left: -4, child: _confettiDot(4, VlonColors.accentPurple)),
          Positioned(bottom: 40, right: -2, child: _confettiDot(5, VlonColors.gradientBottom)),
        ],
      ),
    );
  }

  Widget _confettiDot(double size, Color color) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.6),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildEstimatedDeliveryChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: VlonColors.chipBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.access_time_rounded,
              size: 14, color: VlonColors.accentPurple),
          const SizedBox(width: 6),
          Text(
            'Estimated delivery: $estimatedDelivery',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: VlonColors.accentPurple,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextStepsTimeline() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VlonColors.border),
      ),
      child: Row(
        children: [
          _buildTimelineStep(Icons.local_shipping_outlined, 'Pickup',
              isActive: true, isFirst: true),
          _buildTimelineConnector(),
          _buildTimelineStep(Icons.local_laundry_service_outlined, 'Cleaning'),
          _buildTimelineConnector(),
          _buildTimelineStep(Icons.inventory_2_outlined, 'Delivery',
              isLast: true),
        ],
      ),
    );
  }

  Widget _buildTimelineStep(IconData icon, String label,
      {bool isActive = false, bool isFirst = false, bool isLast = false}) {
    return Expanded(
      child: Column(
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              gradient: isActive ? VlonColors.primaryGradient : null,
              color: isActive ? null : VlonColors.chipBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 16,
              color: isActive ? Colors.white : VlonColors.textGray,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isActive ? VlonColors.textDark : VlonColors.textGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineConnector() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        width: 20,
        height: 1.4,
        color: VlonColors.border,
      ),
    );
  }

  Widget _buildOrderSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VlonColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Order ID',
                style: TextStyle(fontSize: 12, color: VlonColors.textGray),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: VlonColors.chipBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '#$orderId',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: VlonColors.accentPurple,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: VlonColors.border, height: 1),
          ),
          _buildSummaryRow(
            Icons.calendar_today_outlined,
            'Pickup',
            '$pickupDate · $pickupTime',
          ),
          const SizedBox(height: 14),
          _buildSummaryRow(
            Icons.location_on_outlined,
            'Address',
            address,
          ),
          const SizedBox(height: 14),
          _buildSummaryRow(
            Icons.checkroom_outlined,
            'Items',
            '$itemCount ${itemCount == 1 ? 'item' : 'items'}',
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 30,
          width: 30,
          decoration: BoxDecoration(
            color: VlonColors.chipBg,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 15, color: VlonColors.accentPurple),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: VlonColors.textGray,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: VlonColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 54,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: VlonColors.primaryGradient,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: VlonColors.gradientTop.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => OrderTrackingScreen(
                        bookingId: bookingId,
                        orderId: orderId,
                      ),
                    ),
                  );
                },
                child: const Center(
                  child: Text(
                    'Track Order',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: () {
              // FIX: popUntil(isFirst) went back to Splash/Welcome (looked like
              // a logout). Instead, clear the whole stack and open HomeScreen.
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const HomeScreen()),
                (route) => false,
              );
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: VlonColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Back to Home',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: VlonColors.textDark,
              ),
            ),
          ),
        ),
      ],
    );
  }
}