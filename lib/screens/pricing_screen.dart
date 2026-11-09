import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/services/pricing_service.dart';

// ---------------------------------------------------------------------------
// Data models — kept separate from UI.
// ---------------------------------------------------------------------------
class PricingItem {
  final String name;
  final String unit; // e.g. 'per kg', 'per piece'
  final double? price; // nullable — some rates may still be TBD
  const PricingItem(this.name, this.unit, {this.price});
}

class PricingCategory {
  final String title;
  final IconData icon;
  final List<PricingItem> items;
  const PricingCategory(this.title, this.icon, this.items);

  factory PricingCategory.fromFirestore(Map<String, dynamic> data) {
    final title = (data['title'] as String?) ?? '';
    final rawItems = (data['items'] as List?) ?? [];
    return PricingCategory(
      title,
      _iconForTitle(title),
      rawItems.map((raw) {
        final map = raw as Map<String, dynamic>;
        return PricingItem(
          (map['name'] as String?) ?? '',
          (map['unit'] as String?) ?? '',
          price: (map['price'] as num?)?.toDouble(),
        );
      }).toList(),
    );
  }

  // Firestore can't store IconData, so icons are mapped locally by
  // category title. Add a case here whenever a new category is seeded.
  static IconData _iconForTitle(String title) {
    switch (title) {
      case 'Wash & Fold':
        return Icons.local_laundry_service_outlined;
      case 'Dry Clean':
        return Icons.dry_cleaning_outlined;
      case 'Iron Only':
        return Icons.iron_outlined;
      case 'Steam Press':
        return Icons.local_fire_department_outlined;
      default:
        return Icons.checkroom_outlined;
    }
  }
}

class PricingScreen extends StatelessWidget {
  const PricingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pricingService = PricingService();

    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: pricingService.getPricingCategories(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'Pricing not available yet',
                        style: TextStyle(color: VlonColors.textGray),
                      ),
                    );
                  }
                  final categories = docs
                      .map((doc) => PricingCategory.fromFirestore(
                          doc.data() as Map<String, dynamic>))
                      .toList();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    children: [
                      _buildInfoBanner(),
                      const SizedBox(height: 18),
                      ...categories.map(_buildCategoryCard),
                    ],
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
            'Pricing',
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

  Widget _buildInfoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: VlonColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.info_outline, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Final price is calculated at checkout based on actual weight/items',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(PricingCategory category) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: VlonColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VlonColors.border),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Row(
                children: [
                  Container(
                    height: 34,
                    width: 34,
                    decoration: BoxDecoration(
                      color: VlonColors.chipBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(category.icon,
                        color: VlonColors.accentPurple, size: 17),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    category.title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: VlonColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            ...List.generate(category.items.length, (index) {
              final item = category.items[index];
              final isLast = index == category.items.length - 1;
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  border: isLast
                      ? null
                      : const Border(
                          top: BorderSide(color: VlonColors.border, width: 1),
                        ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: VlonColors.textDark,
                      ),
                    ),
                    Text(
                      item.price != null
                          ? '₹${item.price!.toStringAsFixed(0)} ${item.unit}'
                          : 'Coming soon',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: item.price != null
                            ? VlonColors.textDark
                            : VlonColors.textGray,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}