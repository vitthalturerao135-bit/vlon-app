import 'package:flutter/material.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/screens/addressmanagement_screen.dart';
// ---------------------------------------------------------------------------
// Data model — kept separate from UI. price is nullable (same pattern as
// featured services on the home screen) so pricing can be finalized later
// without touching widget code — for now it mirrors the reference values.
// ---------------------------------------------------------------------------
class BagSizeOption {
  final String name;
  final String capacity;
  final IconData icon;
  final double? price;
  const BagSizeOption({
    required this.name,
    required this.capacity,
    required this.icon,
    this.price,
  });
}

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  String _pickupAddress = '42 Azure Ave, 3rd floor';
  String _deliveryAddress = 'Laundry Hub · 10 Coastal Rd';
  int _selectedBagIndex = 0;

  final List<BagSizeOption> _bagOptions = const [
    BagSizeOption(
      name: 'Standard bag',
      capacity: 'Up to 6 kg',
      icon: Icons.checkroom_outlined,
      price: 12,
    ),
    BagSizeOption(
      name: 'Large bag',
      capacity: 'Up to 12 kg',
      icon: Icons.shopping_bag_outlined,
      price: 22,
    ),
  ];

  Future<void> _pickAddress({required bool isPickup}) async {
    // Opens the saved-addresses screen so the person can reuse a saved
    // Home/Office entry instead of retyping it every time.
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddressManagementScreen()),
    );
    // TODO: once AddressManagementScreen returns a selected SavedAddress,
    // update _pickupAddress / _deliveryAddress with the real selection.
  }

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
                    _buildSectionLabel('Pickup details'),
                    const SizedBox(height: 14),
                    _buildAddressField(
                      label: 'Pickup address',
                      value: _pickupAddress,
                      onTap: () => _pickAddress(isPickup: true),
                    ),
                    const SizedBox(height: 16),
                    _buildAddressField(
                      label: 'Delivery address',
                      value: _deliveryAddress,
                      onTap: () => _pickAddress(isPickup: false),
                    ),
                    const SizedBox(height: 26),
                    _buildSectionLabel('Bag size'),
                    const SizedBox(height: 14),
                    _buildBagSizeRow(),
                  ],
                ),
              ),
            ),
            _buildNextButton(),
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
            'Schedule Pickup',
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
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: VlonColors.textDark,
      ),
    );
  }

  Widget _buildAddressField({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: VlonColors.textLabel,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: VlonColors.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VlonColors.inputBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 13,
                      color: VlonColors.textDark,
                    ),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down,
                    color: VlonColors.textGray, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBagSizeRow() {
    return Row(
      children: List.generate(_bagOptions.length, (index) {
        final bag = _bagOptions[index];
        final isSelected = index == _selectedBagIndex;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedBagIndex = index),
            child: Container(
              margin: EdgeInsets.only(
                  right: index != _bagOptions.length - 1 ? 12 : 0),
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
              decoration: BoxDecoration(
                color: VlonColors.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? VlonColors.accentPurple
                      : VlonColors.border,
                  width: isSelected ? 1.6 : 1,
                ),
              ),
              child: Stack(
                children: [
                  if (isSelected)
                    Positioned(
                      top: -8,
                      right: -8,
                      child: Container(
                        height: 22,
                        width: 22,
                        decoration: BoxDecoration(
                          gradient: VlonColors.primaryGradient,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: VlonColors.cardBg, width: 2),
                        ),
                        child: const Icon(Icons.check,
                            size: 12, color: Colors.white),
                      ),
                    ),
                  Column(
                    children: [
                      Container(
                        height: 44,
                        width: 44,
                        decoration: BoxDecoration(
                          gradient: isSelected
                              ? VlonColors.primaryGradient
                              : null,
                          color: isSelected ? null : VlonColors.chipBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          bag.icon,
                          color: isSelected
                              ? Colors.white
                              : VlonColors.accentPurple,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        bag.name,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: VlonColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        bag.capacity,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: VlonColors.textGray,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (bag.price != null)
                        Text(
                          '₹${bag.price!.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: VlonColors.accentPurple,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildNextButton() {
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
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: VlonColors.primaryGradient,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                // TODO: navigate to the booking/order-details screen,
                // carrying pickup/delivery address + selected bag size
              },
              child: const Center(
                child: Text(
                  'Next',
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
    );
  }
}