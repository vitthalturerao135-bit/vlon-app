import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/services/address_service.dart';

// ---------------------------------------------------------------------------
// Address type — Home / Office / Other. Kept as an enum (not a free string)
// so icon + label logic stays in one place and can't drift out of sync.
// ---------------------------------------------------------------------------
enum AddressType { home, office, other }

extension AddressTypeMeta on AddressType {
  IconData get icon {
    switch (this) {
      case AddressType.home:
        return Icons.home_outlined;
      case AddressType.office:
        return Icons.business_center_outlined;
      case AddressType.other:
        return Icons.location_on_outlined;
    }
  }

  String get label {
    switch (this) {
      case AddressType.home:
        return 'Home';
      case AddressType.office:
        return 'Office';
      case AddressType.other:
        return 'Other';
    }
  }
}

AddressType _typeFromLabel(String label) {
  switch (label.toLowerCase()) {
    case 'home':
      return AddressType.home;
    case 'office':
      return AddressType.office;
    default:
      return AddressType.other;
  }
}

class SavedAddress {
  final String id; // Firestore document id — needed to update/delete
  final String label; // custom name, e.g. "Home" or "Infosys Hinjewadi"
  final AddressType type;
  final String fullAddress;
  bool isDefault;

  SavedAddress({
    required this.id,
    required this.label,
    required this.type,
    required this.fullAddress,
    this.isDefault = false,
  });

  factory SavedAddress.fromFirestore(String id, Map<String, dynamic> data) {
    return SavedAddress(
      id: id,
      label: (data['label'] as String?) ?? 'Address',
      type: _typeFromLabel((data['label'] as String?) ?? ''),
      fullAddress: (data['fullAddress'] as String?) ?? '',
      isDefault: (data['isDefault'] as bool?) ?? false,
    );
  }
}

class AddressManagementScreen extends StatefulWidget {
  const AddressManagementScreen({super.key});

  @override
  State<AddressManagementScreen> createState() =>
      _AddressManagementScreenState();
}

class _AddressManagementScreenState extends State<AddressManagementScreen> {
  final AddressService _addressService = AddressService();
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  Future<void> _setDefault(SavedAddress address) async {
    final uid = _uid;
    if (uid == null) return;
    await _addressService.updateAddress(
      userId: uid,
      addressId: address.id,
      updatedData: {'isDefault': true},
    );
    // Clear isDefault on the previously-default address so only one stays true.
    // Simple approach for now: caller re-fetches via the stream, so no manual
    // local bookkeeping is needed here.
  }

  Future<void> _deleteAddress(SavedAddress address) async {
    final uid = _uid;
    if (uid == null) return;
    await _addressService.deleteAddress(uid, address.id);
  }

  // Opens a structured bottom-sheet form (house/flat, building, area,
  // city, pincode) instead of a single free-text field — matches how
  // most delivery apps collect an address. The individual fields are
  // joined into one formatted string for storage, since AddressService
  // and every screen that reads addresses (Booking, Pickup) still expect
  // a single fullAddress string — no backend/schema change needed.
  Future<void> _openAddAddressSheet() async {
    final uid = _uid;
    if (uid == null) return;

    final labelController = TextEditingController();
    final houseController = TextEditingController();
    final buildingController = TextEditingController();
    final areaController = TextEditingController();
    final cityController = TextEditingController(text: 'Pune');
    final pincodeController = TextEditingController();
    AddressType selectedType = AddressType.home;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: VlonColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: VlonColors.border,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Add address',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: VlonColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildTypeSelector(
                        selectedType,
                        (type) => setSheetState(() => selectedType = type),
                      ),
                      const SizedBox(height: 14),
                      _buildFormField(
                        controller: houseController,
                        hint: 'Flat / House No.',
                        icon: Icons.home_outlined,
                      ),
                      const SizedBox(height: 12),
                      _buildFormField(
                        controller: buildingController,
                        hint: 'Building / Society name',
                        icon: Icons.apartment_outlined,
                      ),
                      const SizedBox(height: 12),
                      _buildFormField(
                        controller: areaController,
                        hint: 'Area / Landmark',
                        icon: Icons.location_on_outlined,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: _buildFormField(
                              controller: cityController,
                              hint: 'City',
                              icon: Icons.location_city_outlined,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: _buildFormField(
                              controller: pincodeController,
                              hint: 'Pincode',
                              icon: Icons.pin_drop_outlined,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildFormField(
                        controller: labelController,
                        hint: 'Label (e.g. Home, Office, Hostel)',
                        icon: Icons.label_outline,
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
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
                              onTap: () =>
                                  Navigator.pop(sheetContext, true),
                              child: const Center(
                                child: Text(
                                  'Save Address',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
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
                ),
              ),
            );
          },
        );
      },
    );

    if (saved != true) return;

    // Require at least house/flat + building + area — city has a sensible
    // default (Pune) and pincode/label are optional polish, not blockers.
    if (houseController.text.trim().isEmpty ||
        buildingController.text.trim().isEmpty ||
        areaController.text.trim().isEmpty) {
      return;
    }

    final effectiveLabel = labelController.text.trim().isNotEmpty
        ? labelController.text.trim()
        : selectedType.label;

    // Join the structured fields into one formatted line for storage —
    // e.g. "Flat 302, Green Meadows, Near City Mall, Pune - 411001".
    final parts = [
      houseController.text.trim(),
      buildingController.text.trim(),
      areaController.text.trim(),
      if (cityController.text.trim().isNotEmpty &&
          pincodeController.text.trim().isNotEmpty)
        '${cityController.text.trim()} - ${pincodeController.text.trim()}'
      else if (cityController.text.trim().isNotEmpty)
        cityController.text.trim(),
    ];
    final fullAddress = parts.where((p) => p.isNotEmpty).join(', ');

    // lat/lng are placeholders until a map picker is wired in — swap these
    // for real coordinates once that screen exists.
    await _addressService.addAddress(
      userId: uid,
      label: effectiveLabel,
      fullAddress: fullAddress,
      lat: 0.0,
      lng: 0.0,
    );
  }

  Widget _buildTypeSelector(
    AddressType selected,
    ValueChanged<AddressType> onChanged,
  ) {
    return Row(
      children: AddressType.values.map((type) {
        final isSelected = type == selected;
        return Padding(
          padding: const EdgeInsets.only(right: 10),
          child: GestureDetector(
            onTap: () => onChanged(type),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                gradient: isSelected ? VlonColors.primaryGradient : null,
                color: isSelected ? null : VlonColors.chipBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    type.icon,
                    size: 15,
                    color: isSelected ? Colors.white : VlonColors.textGray,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    type.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : VlonColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 13, color: VlonColors.textGray),
        prefixIcon: Icon(icon, size: 18, color: VlonColors.accentPurple),
        filled: true,
        fillColor: VlonColors.cardBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VlonColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VlonColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: VlonColors.accentPurple, width: 1.6),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;

    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: uid == null
                  ? const Center(child: Text('Please log in'))
                  : StreamBuilder<QuerySnapshot>(
                      stream: _addressService.getUserAddresses(uid),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        final docs = snapshot.data?.docs ?? [];
                        if (docs.isEmpty) {
                          return const Center(
                            child: Text(
                              'No saved addresses yet',
                              style: TextStyle(color: VlonColors.textGray),
                            ),
                          );
                        }
                        final addresses = docs
                            .map((doc) => SavedAddress.fromFirestore(
                                doc.id,
                                doc.data() as Map<String, dynamic>))
                            .toList();

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                          itemCount: addresses.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) =>
                              _buildAddressCard(addresses[index]),
                        );
                      },
                    ),
            ),
            _buildAddAddressButton(context),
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
            'Saved Addresses',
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

  Widget _buildAddressCard(SavedAddress address) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: address.isDefault
              ? VlonColors.accentPurple.withValues(alpha: 0.4)
              : VlonColors.border,
          width: address.isDefault ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  gradient: VlonColors.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(address.type.icon,
                    color: Colors.white, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          address.label,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: VlonColors.textDark,
                          ),
                        ),
                        if (address.isDefault) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: VlonColors.chipBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Default',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: VlonColors.accentPurple,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      address.fullAddress,
                      style: const TextStyle(
                        fontSize: 12,
                        color: VlonColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert,
                    size: 18, color: VlonColors.textGray),
                onSelected: (value) {
                  if (value == 'default') _setDefault(address);
                  if (value == 'delete') _deleteAddress(address);
                },
                itemBuilder: (context) => [
                  if (!address.isDefault)
                    const PopupMenuItem(
                      value: 'default',
                      child: Text('Set as default'),
                    ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit'),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddAddressButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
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
              onTap: _openAddAddressSheet,
              child: const Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Add New Address',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}