import 'package:flutter/material.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/screens/addressmanagement_screen.dart';

// ---------------------------------------------------------------------------
// Data models — kept separate from UI.
// ---------------------------------------------------------------------------
class ServiceType {
  final String name;
  final String subtitle;
  final IconData icon;
  const ServiceType(this.name, this.subtitle, this.icon);
}

class PickupScreen extends StatefulWidget {
  const PickupScreen({super.key});

  @override
  State<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends State<PickupScreen> {
  String _address = '22 Bluewater St, Pune';
  late List<DateTime> _next7Days;
  DateTime? _selectedDate;
  int _selectedSlot = 0;
  int _selectedService = 0;

  final List<String> _slots = const ['8–11 AM', '12–3 PM', '5–8 PM'];

  final List<ServiceType> _services = const [
    ServiceType('Wash & Fold', 'Everyday laundry', Icons.local_laundry_service_outlined),
    ServiceType('Dry Clean', 'Formal & delicate wear', Icons.dry_cleaning_outlined),
    ServiceType('Iron Only', 'Pressed & ready', Icons.iron_outlined),
  ];

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _next7Days = List.generate(
        7, (i) => DateTime(today.year, today.month, today.day + i));
    _selectedDate = _next7Days[0];
  }

  Future<void> _changeAddress() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddressManagementScreen()),
    );
    // TODO: update _address once AddressManagementScreen returns a selection.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroHeader(context),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildStepLabel('01', 'Pickup address'),
                          const SizedBox(height: 10),
                          _buildAddressCard(),
                          const SizedBox(height: 26),
                          _buildStepLabel('02', 'Date & time'),
                          const SizedBox(height: 10),
                          _buildDateStrip(),
                          const SizedBox(height: 12),
                          _buildSlotRow(),
                          const SizedBox(height: 26),
                          _buildStepLabel('03', 'What needs cleaning?'),
                          const SizedBox(height: 10),
                          _buildServiceList(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildRequestButton(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  Widget _buildHeroHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: const BoxDecoration(
        gradient: VlonColors.primaryGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_ios_new,
                    size: 18, color: Colors.white),
              ),
              const SizedBox(width: 10),
              const Text(
                'Request Pickup',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: const Icon(Icons.local_shipping_outlined,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  "Let's get your laundry\nmoving in minutes",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepLabel(String number, String title) {
    return Row(
      children: [
        Container(
          height: 22,
          width: 22,
          decoration: BoxDecoration(
            gradient: VlonColors.primaryGradient,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: VlonColors.textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildAddressCard() {
    return GestureDetector(
      onTap: _changeAddress,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: VlonColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VlonColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.location_on_outlined,
                color: VlonColors.accentPurple, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _address,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: VlonColors.textDark,
                ),
              ),
            ),
            const Icon(Icons.chevron_right,
                color: VlonColors.textGray, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildDateStrip() {
    const weekdayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return SizedBox(
      height: 66,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _next7Days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final date = _next7Days[index];
          final isSelected = _selectedDate != null &&
              date.day == _selectedDate!.day &&
              date.month == _selectedDate!.month;
          return GestureDetector(
            onTap: () => setState(() => _selectedDate = date),
            child: Container(
              width: 50,
              decoration: BoxDecoration(
                gradient: isSelected ? VlonColors.primaryGradient : null,
                color: isSelected ? null : VlonColors.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? Colors.transparent : VlonColors.border,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: VlonColors.gradientTop.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekdayLabels[date.weekday % 7],
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white70 : VlonColors.textGray,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.white : VlonColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSlotRow() {
    return Row(
      children: List.generate(_slots.length, (index) {
        final isSelected = index == _selectedSlot;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedSlot = index),
            child: Container(
              margin: EdgeInsets.only(right: index != _slots.length - 1 ? 10 : 0),
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                color: isSelected
                    ? VlonColors.accentPurple.withValues(alpha: 0.08)
                    : VlonColors.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? VlonColors.accentPurple : VlonColors.border,
                  width: isSelected ? 1.4 : 1,
                ),
              ),
              child: Text(
                _slots[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? VlonColors.accentPurple : VlonColors.textDark,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildServiceList() {
    return Column(
      children: List.generate(_services.length, (index) {
        final service = _services[index];
        final isSelected = index == _selectedService;
        return Padding(
          padding: EdgeInsets.only(
              bottom: index != _services.length - 1 ? 10 : 0),
          child: GestureDetector(
            onTap: () => setState(() => _selectedService = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: VlonColors.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? VlonColors.accentPurple
                      : VlonColors.border,
                  width: isSelected ? 1.6 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: VlonColors.gradientTop.withValues(alpha: 0.12),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      gradient: isSelected ? VlonColors.primaryGradient : null,
                      color: isSelected ? null : VlonColors.chipBg,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      service.icon,
                      color: isSelected ? Colors.white : VlonColors.accentPurple,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service.name,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: VlonColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          service.subtitle,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: VlonColors.textGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    height: 22,
                    width: 22,
                    decoration: BoxDecoration(
                      gradient: isSelected ? VlonColors.primaryGradient : null,
                      color: isSelected ? null : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? Colors.transparent
                            : VlonColors.border,
                        width: 1.4,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check,
                            size: 13, color: Colors.white)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildRequestButton() {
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
        height: 54,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: VlonColors.primaryGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: VlonColors.gradientTop.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                // TODO: submit pickup request — carries address, date,
                // time slot, and selected service to booking/confirmation.
              },
              child: const Center(
                child: Text(
                  'Request Pickup',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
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