import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/services/booking_service.dart';
import 'package:vlon/widgets/custom_snackbar.dart';

class TrackingStep {
  final String title;
  final String subtitle;
  final IconData icon;
  const TrackingStep(this.title, this.subtitle, this.icon);
}

// Status flow:
// awaiting_payment -> pending -> picked_up -> at_vendor -> ready -> delivered
// Returns -1 for awaiting_payment (no timeline step is active yet).
int _stepIndexForStatus(String? status) {
  switch (status) {
    case 'awaiting_payment':
      return -1;
    case 'pending':
      return 0;
    case 'picked_up':
      return 1;
    case 'at_vendor':
      return 2;
    case 'ready':
      return 3;
    case 'delivered':
      return 4;
    default:
      return 0;
  }
}

class OrderTrackingScreen extends StatefulWidget {
  // Pass a real Firestore booking id to load live status, address and
  // payment info. If omitted, the screen falls back to the static demo values.
  final String? bookingId;

  final String orderId;
  final int currentStepIndex;
  final String address;
  final String estimatedDelivery;

  const OrderTrackingScreen({
    super.key,
    this.bookingId,
    this.orderId = 'VL1102',
    this.currentStepIndex = 1,
    this.address = '22 Bluewater St, Pune',
    this.estimatedDelivery = 'Tomorrow, by 6 PM',
  });

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final BookingService _bookingService = BookingService();
  late Razorpay _razorpay;
  bool _paying = false;

  static const List<TrackingStep> _steps = [
    TrackingStep('Pickup Scheduled', 'Order confirmed',
        Icons.event_available_outlined),
    TrackingStep('Picked Up', 'Agent collected your laundry',
        Icons.local_shipping_outlined),
    TrackingStep('At Laundry', 'Being washed & cleaned',
        Icons.local_laundry_service_outlined),
    TrackingStep('Ready', 'Ready for delivery', Icons.two_wheeler_outlined),
    TrackingStep('Delivered', 'Order completed', Icons.inventory_2_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaySuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPayError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  void _showError(String msg) {
    CustomSnackbar().showCustomSnackbar(
      context,
      msg,
      bgColor: const Color(0xFFDC2626),
    );
  }

  // ---- Retry payment for an 'awaiting_payment' booking (same booking id,
  // so no duplicate orders are created). -----------------------------------
  void _retryPayment(Map<String, dynamic> booking) {
    final id = widget.bookingId;
    if (id == null) return;
    final amount = (booking['totalAmount'] as num?)?.toDouble() ?? 0;
    if (amount <= 0) return;

    setState(() => _paying = true);
    try {
      _razorpay.open({
        'key': 'rzp_test_Th0OGOBizSmHyr', // Key ID only
        'amount': (amount * 100).round(),
        'currency': 'INR',
        'name': 'VLON',
        'description': 'Laundry booking',
        'prefill': {'email': FirebaseAuth.instance.currentUser?.email ?? ''},
        'notes': {'bookingId': id},
      });
    } catch (e) {
      setState(() => _paying = false);
      _showError('Could not open payment. Please try again');
    }
  }

  Future<void> _onPaySuccess(PaymentSuccessResponse r) async {
    final id = widget.bookingId;
    if (id == null) return;
    try {
      await _bookingService.markOnlinePaid(id, r.paymentId ?? '');
    } catch (e) {
      if (mounted) {
        _showError('Payment received but update failed. '
            'Contact support. Payment ID: ${r.paymentId}');
      }
    }
    if (mounted) setState(() => _paying = false);
  }

  Future<void> _onPayError(PaymentFailureResponse r) async {
    final id = widget.bookingId;
    if (id != null) {
      try {
        await _bookingService.markOnlineFailed(id);
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _paying = false);
    _showError('Payment failed: ${r.message ?? "try again"}');
  }

  // ---------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: widget.bookingId == null
                  ? _buildBody(null)
                  : StreamBuilder(
                      stream: _bookingService.watchBooking(widget.bookingId!),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                              child: Text('Error: ${snapshot.error}'));
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        return _buildBody(snapshot.data!.data());
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(Map<String, dynamic>? booking) {
    final status = booking?['status'] as String?;
    final stepIndex = booking != null
        ? _stepIndexForStatus(status)
        : widget.currentStepIndex;
    final awaitingPayment = status == 'awaiting_payment';
    final orderId = widget.bookingId != null
        ? widget.bookingId!.substring(0, 6).toUpperCase()
        : widget.orderId;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (awaitingPayment)
            _buildAwaitingPaymentBanner(booking!)
          else
            _buildStatusBanner(stepIndex),
          const SizedBox(height: 22),
          _buildInfoRow(orderId, booking),
          const SizedBox(height: 14),
          _buildPaymentCard(booking),
          const SizedBox(height: 26),
          const Text(
            'Order Status',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: VlonColors.textDark,
            ),
          ),
          const SizedBox(height: 14),
          _buildTimeline(stepIndex, status == 'delivered'),
          const SizedBox(height: 26),
          _buildSupportCard(),
        ],
      ),
    );
  }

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
            'Track Order',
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

  Widget _buildStatusBanner(int stepIndex) {
    final currentStep = _steps[stepIndex.clamp(0, _steps.length - 1)];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: VlonColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: VlonColors.gradientTop.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(currentStep.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentStep.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  currentStep.subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Shown instead of the normal banner while an online payment is incomplete.
  Widget _buildAwaitingPaymentBanner(Map<String, dynamic> booking) {
    final amount = (booking['totalAmount'] as num?)?.toDouble() ?? 0;
    final failed = booking['paymentStatus'] == 'failed';
    const orange = Color(0xFFF59E0B);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: orange.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: orange.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_bottom_rounded,
                  color: orange, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  failed ? 'Payment failed' : 'Payment pending',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: VlonColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Your order will be scheduled for pickup once payment is complete.',
            style: TextStyle(fontSize: 12, color: VlonColors.textGray),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: _paying ? null : () => _retryPayment(booking),
              style: ElevatedButton.styleFrom(
                backgroundColor: VlonColors.accentPurple,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _paying
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      'Pay ₹${amount.toStringAsFixed(0)} now',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String orderId, Map<String, dynamic>? booking) {
    final date = booking?['pickupDate'] as String?;
    final slot = booking?['pickupSlot'] as String?;
    final pickupText = (date != null && slot != null)
        ? '$date · $slot'
        : widget.estimatedDelivery;
    return Row(
      children: [
        Expanded(
          child: _buildInfoChip(Icons.tag_outlined, 'Order ID', '#$orderId'),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildInfoChip(
              date != null ? Icons.event_outlined : Icons.access_time_rounded,
              date != null ? 'Pickup' : 'Est. delivery',
              pickupText),
        ),
      ],
    );
  }

  Widget _buildInfoChip(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: VlonColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: VlonColors.accentPurple),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: VlonColors.textGray),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: VlonColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  // Payment card: method + status, for both COD and ONLINE.
  Widget _buildPaymentCard(Map<String, dynamic>? booking) {
    final method = (booking?['paymentMethod'] as String?) ?? 'COD';
    final payStatus = (booking?['paymentStatus'] as String?) ?? 'pending';
    final isOnline = method == 'ONLINE';
    final isPaid = payStatus == 'paid';
    final isFailed = payStatus == 'failed';

    final title = isOnline ? 'Online Payment' : 'Cash on Delivery';
    final String subtitle;
    if (isPaid) {
      subtitle = isOnline ? 'Paid online' : 'Cash received';
    } else if (isFailed) {
      subtitle = 'Payment failed. Please retry';
    } else {
      subtitle = isOnline ? 'Waiting for payment' : 'Pay cash when delivered';
    }

    const green = Color(0xFF16A34A);
    const red = Color(0xFFDC2626);
    final badgeColor = isPaid
        ? green
        : isFailed
            ? red
            : VlonColors.accentPurple;
    final badgeText = isPaid
        ? 'Paid'
        : isFailed
            ? 'Failed'
            : 'Pending';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VlonColors.border),
      ),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: VlonColors.chipBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              isOnline ? Icons.credit_card : Icons.payments_outlined,
              color: VlonColors.accentPurple,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: VlonColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                      fontSize: 11.5, color: VlonColors.textGray),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: badgeColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline(int stepIndex, bool allDone) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VlonColors.border),
      ),
      child: Column(
        children: List.generate(_steps.length, (index) {
          final step = _steps[index];
          final isCompleted = allDone || index < stepIndex;
          final isActive = !allDone && index == stepIndex;
          final isLast = index == _steps.length - 1;
          final isDone = isCompleted || isActive;

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      height: 30,
                      width: 30,
                      decoration: BoxDecoration(
                        gradient: isDone ? VlonColors.primaryGradient : null,
                        color: isDone ? null : VlonColors.chipBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isCompleted ? Icons.check : step.icon,
                        size: 15,
                        color: isDone ? Colors.white : VlonColors.textGray,
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: isCompleted
                              ? VlonColors.accentPurple
                              : VlonColors.border,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 22, top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                isActive ? FontWeight.w800 : FontWeight.w600,
                            color: isDone
                                ? VlonColors.textDark
                                : VlonColors.textGray,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          step.subtitle,
                          style: const TextStyle(
                            fontSize: 11,
                            color: VlonColors.textGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSupportCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VlonColors.chipBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.headset_mic_outlined,
              color: VlonColors.accentPurple, size: 20),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Need help with this order?',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: VlonColors.textDark,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              // TODO: navigate to support/contact screen
            },
            child: const Text(
              'Contact us',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: VlonColors.accentPurple,
              ),
            ),
          ),
        ],
      ),
    );
  }
}