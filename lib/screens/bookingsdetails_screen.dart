import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/services/booking_service.dart';
import 'package:vlon/services/address_service.dart';
import 'package:vlon/services/pricing_service.dart';
import 'package:vlon/widgets/custom_snackbar.dart';
import 'package:vlon/screens/addressmanagement_screen.dart';
import 'package:vlon/screens/order_confirmation_screen.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class OrderLineItem {
  final String name;
  final double? pricePerItem;
  int quantity;
  OrderLineItem(this.name, {this.pricePerItem, this.quantity = 0});
}

class TimeSlot {
  final String label;
  const TimeSlot(this.label);
}

class BookingScreen extends StatefulWidget {
  // When opened from a Featured Service tap on Home, this pre-selects that
  // item's quantity to 1 so the user lands straight into an active order.
  final String? initialCategory;
  const BookingScreen({super.key, this.initialCategory});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late Razorpay _razorpay;

  // 'COD' or 'ONLINE' (same strings are stored in Firestore)
  String paymentMethod = 'COD';

  // Booking created for an online payment that hasn't succeeded yet.
  // Re-used on retry so the customer never gets duplicate bookings.
  String? _pendingBookingId;

  final BookingService _bookingService = BookingService();
  final AddressService _addressService = AddressService();
  final PricingService _pricingService = PricingService();

  bool _isBooking = false;

  late List<DateTime> _next14Days;
  DateTime? _selectedDate;
  int _selectedSlotIndex = 0;

  final List<TimeSlot> _timeSlots = const [
    TimeSlot('Morning\n8–11 AM'),
    TimeSlot('Afternoon\n12–3 PM'),
    TimeSlot('Evening\n5–8 PM'),
  ];

  late List<OrderLineItem> _orderItems;

  String? _selectedAddressLabel;
  String? _selectedAddressFull;

  Map<String, double> _categoryUnitPrice = {};
  bool _pricingLoaded = false;

  @override
  void initState() {
    super.initState();

    // Razorpay setup
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);

    final today = DateTime.now();
    _next14Days = List.generate(
        14, (i) => DateTime(today.year, today.month, today.day + i));
    _selectedDate = _next14Days[1];

    _orderItems = [
      OrderLineItem('Wash & Fold',
          quantity: widget.initialCategory == 'Wash & Fold' ? 1 : 0),
      OrderLineItem('Dry Clean',
          quantity: widget.initialCategory == 'Dry Clean' ? 1 : 0),
      OrderLineItem('Iron Only',
          quantity: widget.initialCategory == 'Iron Only' ? 1 : 0),
      OrderLineItem('Steam Press',
          quantity: widget.initialCategory == 'Steam Press' ? 1 : 0),
    ];

    _loadPricing();
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _loadPricing() async {
    final snapshot = await _pricingService.getPricingCategories().first;
    final prices = <String, double>{};
    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final title = data['title'] as String?;
      final items = data['items'] as List?;
      if (title == null || items == null || items.isEmpty) continue;
      final firstItem = items.first as Map<String, dynamic>;
      final price = (firstItem['price'] as num?)?.toDouble();
      if (price != null) prices[title] = price;
    }
    if (!mounted) return;
    setState(() {
      _categoryUnitPrice = prices;
      _pricingLoaded = true;
    });
  }

  int get _totalItems =>
      _orderItems.fold(0, (sum, item) => sum + item.quantity);

  double get _totalAmount {
    double total = 0;
    for (final item in _orderItems) {
      final unitPrice = _categoryUnitPrice[item.name] ?? 0;
      total += unitPrice * item.quantity;
    }
    return total;
  }

  void _updateQuantity(int index, int delta) {
    setState(() {
      final newQty = _orderItems[index].quantity + delta;
      if (newQty >= 0) _orderItems[index].quantity = newQty;
    });
  }

  void _showError(String msg) {
    CustomSnackbar().showCustomSnackbar(
      context,
      msg,
      bgColor: const Color(0xFFDC2626),
    );
  }

  // ---------------------------------------------------------------------
  // Booking helpers
  // ---------------------------------------------------------------------
  List<Map<String, dynamic>> _bookedItems() {
    return _orderItems
        .where((item) => item.quantity > 0)
        .map((item) => <String, dynamic>{
              'name': item.name,
              'quantity': item.quantity,
              'unitPrice': _categoryUnitPrice[item.name] ?? 0,
            })
        .toList();
  }

  String get _pickupDateString {
    final d = _selectedDate ?? _next14Days[1];
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String get _pickupSlotString =>
      _timeSlots[_selectedSlotIndex].label.replaceAll('\n', ' ');

  // Creates the booking, or updates the earlier unpaid one on a retry.
  Future<String> _saveBooking(String uid) async {
    final existingId = _pendingBookingId;
    if (existingId != null) {
      await _bookingService.updateUnpaidBooking(
        bookingId: existingId,
        pickupAddress: _selectedAddressFull!,
        deliveryAddress: _selectedAddressFull!,
        totalAmount: _totalAmount.round(),
        items: _bookedItems(),
        pickupDate: _pickupDateString,
        pickupSlot: _pickupSlotString,
        paymentMethod: paymentMethod,
      );
      return existingId;
    }
    return _bookingService.createBooking(
      userId: uid,
      pickupAddress: _selectedAddressFull!,
      deliveryAddress: _selectedAddressFull!,
      totalAmount: _totalAmount.round(),
      items: _bookedItems(),
      pickupDate: _pickupDateString,
      pickupSlot: _pickupSlotString,
      paymentMethod: paymentMethod,
    );
  }

  // ---------------------------------------------------------------------
  // Checkout
  //   COD    -> booking saved as 'pending', go to confirmation.
  //   ONLINE -> booking saved as 'awaiting_payment', Razorpay opens;
  //             success flips it to 'pending' + 'paid'.
  // ---------------------------------------------------------------------
  Future<void> _handleCheckout() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showError('Please log in to book');
      return;
    }
    if (_selectedAddressFull == null || _selectedAddressFull!.isEmpty) {
      _showError('Please add or select a pickup address');
      return;
    }
    if (_totalAmount <= 0) {
      _showError('Prices are still loading. Please try again');
      return;
    }

    setState(() => _isBooking = true);
    try {
      final bookingId = await _saveBooking(uid);

      if (paymentMethod == 'COD') {
        _pendingBookingId = null;
        _goToConfirmation(bookingId);
        return;
      }

      // ONLINE
      _pendingBookingId = bookingId;
      _openRazorpayCheckout(bookingId);
      // _isBooking is reset in the payment callbacks.
    } catch (e) {
      debugPrint('Checkout error: $e');
      if (!mounted) return;
      setState(() => _isBooking = false);
      _showError('Booking failed. Please try again');
    }
  }

  void _openRazorpayCheckout(String bookingId) {
    final user = FirebaseAuth.instance.currentUser;
    final options = {
      'key': 'rzp_test_Th0OGOBizSmHyr', // Key ID only. NEVER put the secret here.
      'amount': (_totalAmount * 100).round(), // paise
      'currency': 'INR',
      'name': 'VLON',
      'description': 'Laundry booking',
      'prefill': {'email': user?.email ?? ''},
      'notes': {'bookingId': bookingId},
    };
    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Razorpay open error: $e');
      if (mounted) setState(() => _isBooking = false);
      _showError('Could not open payment. Please try again');
    }
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    final id = _pendingBookingId;
    if (id == null) return;
    try {
      await _bookingService.markOnlinePaid(id, response.paymentId ?? '');
      _pendingBookingId = null;
      _goToConfirmation(id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBooking = false);
      // Money has been charged, so tell the customer clearly.
      _showError('Payment received but order update failed. '
          'Contact support. Payment ID: ${response.paymentId}');
    }
  }

  Future<void> _handlePaymentError(PaymentFailureResponse response) async {
    final id = _pendingBookingId;
    if (id != null) {
      try {
        await _bookingService.markOnlineFailed(id);
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _isBooking = false);
    _showError('Payment failed: ${response.message ?? "try again"}');
  }

  void _handleExternalWallet(ExternalWalletResponse response) {}

  void _goToConfirmation(String bookingId) {
    if (!mounted) return;
    final d = _selectedDate;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => OrderConfirmationScreen(
          bookingId: bookingId,
          orderId: bookingId.substring(0, 6).toUpperCase(),
          pickupDate: d != null ? '${d.day}/${d.month}' : 'Today',
          pickupTime: _pickupSlotString,
          address: _selectedAddressFull ?? '',
          itemCount: _totalItems,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // UI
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAddressCard(),
                    const SizedBox(height: 22),
                    _buildDateSectionHeader(),
                    const SizedBox(height: 10),
                    _buildDateStrip(),
                    const SizedBox(height: 22),
                    _buildSectionLabel('Pickup time'),
                    const SizedBox(height: 10),
                    _buildTimeSlotRow(),
                    const SizedBox(height: 22),
                    _buildSectionLabel('Items'),
                    const SizedBox(height: 10),
                    _buildOrderCard(),
                    const SizedBox(height: 22),
                    _buildSectionLabel('Payment'),
                    const SizedBox(height: 10),
                    _buildPaymentCard(),
                  ],
                ),
              ),
            ),
            _buildStickyCheckoutBar(),
          ],
        ),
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
            'Booking Details',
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

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: VlonColors.textDark,
      ),
    );
  }

  Widget _buildDateSectionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildSectionLabel('Pickup date'),
        GestureDetector(
          onTap: _openCalendarPicker,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: VlonColors.chipBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              size: 16,
              color: VlonColors.accentPurple,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openCalendarPicker() async {
    final now = DateTime.now();
    final initial = _selectedDate ?? _next14Days[1];
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year, now.month + 3, now.day),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: VlonColors.accentPurple,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;

    setState(() {
      final alreadyInStrip = _next14Days.any((d) =>
          d.year == picked.year &&
          d.month == picked.month &&
          d.day == picked.day);
      if (!alreadyInStrip) {
        _next14Days = [..._next14Days, picked]
          ..sort((a, b) => a.compareTo(b));
      }
      _selectedDate = picked;
    });
  }

  Widget _buildAddressCard() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return _buildAddressCardShell(
        label: 'No address',
        fullAddress: 'Please log in',
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _addressService.getUserAddresses(uid),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _buildAddressCardShell(
            label: 'No saved address',
            fullAddress: 'Add an address to continue',
          );
        }

        final addressDocs =
            docs.map((d) => d.data() as Map<String, dynamic>).toList();
        final defaultAddress = addressDocs.firstWhere(
          (a) => (a['isDefault'] as bool?) ?? false,
          orElse: () => addressDocs.first,
        );

        final label = (defaultAddress['label'] as String?) ?? 'Address';
        final fullAddress = (defaultAddress['fullAddress'] as String?) ?? '';

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (_selectedAddressFull != fullAddress) {
            setState(() {
              _selectedAddressLabel = label;
              _selectedAddressFull = fullAddress;
            });
          }
        });

        return _buildAddressCardShell(label: label, fullAddress: fullAddress);
      },
    );
  }

  Widget _buildAddressCardShell({
    required String label,
    required String fullAddress,
  }) {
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
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              gradient: VlonColors.primaryGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.home_outlined,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: VlonColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  fullAddress,
                  style: const TextStyle(
                      fontSize: 12, color: VlonColors.textGray),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const AddressManagementScreen()),
              );
            },
            child: const Text(
              'Change',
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

  Widget _buildDateStrip() {
    const weekdayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final headerMonth = _selectedDate ?? _next14Days.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${monthNames[headerMonth.month - 1]} ${headerMonth.year}',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: VlonColors.textGray,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _next14Days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final date = _next14Days[index];
              final isSelected = _selectedDate != null &&
                  date.year == _selectedDate!.year &&
                  date.month == _selectedDate!.month &&
                  date.day == _selectedDate!.day;

              final dayLabel = index == 0
                  ? 'Today'
                  : index == 1
                      ? 'Tomorrow'
                      : weekdayLabels[date.weekday % 7];

              return GestureDetector(
                onTap: () => setState(() => _selectedDate = date),
                child: Container(
                  width: 56,
                  decoration: BoxDecoration(
                    gradient: isSelected ? VlonColors.primaryGradient : null,
                    color: isSelected ? null : VlonColors.cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color:
                          isSelected ? Colors.transparent : VlonColors.border,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white70
                              : VlonColors.textGray,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color:
                              isSelected ? Colors.white : VlonColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTimeSlotRow() {
    return Row(
      children: List.generate(_timeSlots.length, (index) {
        final isSelected = index == _selectedSlotIndex;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedSlotIndex = index),
            child: Container(
              margin: EdgeInsets.only(
                  right: index != _timeSlots.length - 1 ? 10 : 0),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                gradient: isSelected ? VlonColors.primaryGradient : null,
                color: isSelected ? null : VlonColors.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? Colors.transparent : VlonColors.border,
                ),
              ),
              child: Text(
                _timeSlots[index].label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: isSelected ? Colors.white : VlonColors.textDark,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildOrderCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VlonColors.border),
      ),
      child: Column(
        children: List.generate(_orderItems.length, (index) {
          final item = _orderItems[index];
          final isLast = index == _orderItems.length - 1;
          final unitPrice = _categoryUnitPrice[item.name];
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: isLast
                  ? null
                  : const Border(
                      bottom: BorderSide(color: VlonColors.border, width: 1),
                    ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: VlonColors.textDark,
                        ),
                      ),
                      if (_pricingLoaded)
                        Text(
                          unitPrice != null
                              ? '₹${unitPrice.toStringAsFixed(0)} each'
                              : 'Price unavailable',
                          style: const TextStyle(
                            fontSize: 11,
                            color: VlonColors.textGray,
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    _buildStepperButton(
                      icon: Icons.remove,
                      onTap: () => _updateQuantity(index, -1),
                      filled: false,
                    ),
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${item.quantity}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: VlonColors.textDark,
                        ),
                      ),
                    ),
                    _buildStepperButton(
                      icon: Icons.add,
                      onTap: () => _updateQuantity(index, 1),
                      filled: true,
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepperButton({
    required IconData icon,
    required VoidCallback onTap,
    required bool filled,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 26,
        width: 26,
        decoration: BoxDecoration(
          gradient: filled ? VlonColors.primaryGradient : null,
          color: filled ? null : VlonColors.chipBg,
          shape: BoxShape.circle,
        ),
        child: Icon(icon,
            size: 14, color: filled ? Colors.white : VlonColors.textGray),
      ),
    );
  }

  Widget _buildPaymentCard() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => paymentMethod = 'COD'),
            child: _paymentOptionTile(
              icon: Icons.payments_outlined,
              title: 'Cash on Delivery',
              subtitle: 'Pay when delivered',
              selected: paymentMethod == 'COD',
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => paymentMethod = 'ONLINE'),
            child: _paymentOptionTile(
              icon: Icons.credit_card,
              title: 'Pay Online',
              subtitle: 'Card / UPI / Wallet',
              selected: paymentMethod == 'ONLINE',
            ),
          ),
        ),
      ],
    );
  }

  Widget _paymentOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? VlonColors.accentPurple : VlonColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: VlonColors.accentPurple, size: 18),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: VlonColors.textDark,
            ),
          ),
          Text(
            subtitle,
            style:
                const TextStyle(fontSize: 10.5, color: VlonColors.textGray),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyCheckoutBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$_totalItems ${_totalItems == 1 ? 'item' : 'items'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: VlonColors.textGray,
                  ),
                ),
                Text(
                  _pricingLoaded
                      ? '₹${_totalAmount.toStringAsFixed(0)}'
                      : 'Calculating…',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: VlonColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: VlonColors.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: (_totalItems == 0 || _isBooking)
                        ? null
                        : _handleCheckout,
                    child: Center(
                      child: _isBooking
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.2,
                              ),
                            )
                          : Text(
                              paymentMethod == 'ONLINE'
                                  ? 'Pay & Book'
                                  : 'Confirm Booking',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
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
}