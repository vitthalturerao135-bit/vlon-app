import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/services/membership_service.dart';

// ---------------------------------------------------------------------------
// Data model — kept separate from UI. price nullable follows the same
// pattern used across the app for pricing not yet finalized.
// ---------------------------------------------------------------------------
class MembershipPlan {
  final String name;
  final double? monthlyPrice;
  final String tagline;
  final List<String> features;
  final bool isCurrent;
  final bool isRecommended;

  const MembershipPlan({
    required this.name,
    this.monthlyPrice,
    required this.tagline,
    required this.features,
    this.isCurrent = false,
    this.isRecommended = false,
  });

  factory MembershipPlan.fromFirestore(Map<String, dynamic> data) {
    return MembershipPlan(
      name: (data['name'] as String?) ?? '',
      monthlyPrice: (data['monthlyPrice'] as num?)?.toDouble(),
      tagline: (data['tagline'] as String?) ?? '',
      features: (data['benefits'] as List?)?.cast<String>() ?? [],
      isRecommended: (data['isRecommended'] as bool?) ?? false,
      // isCurrent isn't tracked in Firestore yet — no field marks which
      // plan a user has actually purchased. Wire this to the user's
      // profile once membership purchases are implemented.
      isCurrent: false,
    );
  }
}

class MembershipScreen extends StatelessWidget {
  const MembershipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final membershipService = MembershipService();

    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: membershipService.getMembershipPlans(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No plans available yet',
                        style: TextStyle(color: VlonColors.textGray),
                      ),
                    );
                  }
                  final plans = docs
                      .map((doc) => MembershipPlan.fromFirestore(
                          doc.data() as Map<String, dynamic>))
                      .toList();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    children: [
                      _buildHeaderText(),
                      const SizedBox(height: 20),
                      ...plans.map((plan) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _buildPlanCard(plan),
                          )),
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
            'Membership',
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

  Widget _buildHeaderText() {
    return const Text(
      'Choose a plan that fits how often you send laundry out',
      style: TextStyle(
        fontSize: 13,
        color: VlonColors.textGray,
        height: 1.4,
      ),
    );
  }

  Widget _buildPlanCard(MembershipPlan plan) {
    final isHighlighted = plan.isRecommended;
    return Container(
      decoration: BoxDecoration(
        gradient: isHighlighted ? VlonColors.primaryGradient : null,
        color: isHighlighted ? null : VlonColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: plan.isCurrent && !isHighlighted
              ? VlonColors.accentPurple
              : VlonColors.border,
          width: plan.isCurrent && !isHighlighted ? 1.4 : 1,
        ),
        boxShadow: isHighlighted
            ? [
                BoxShadow(
                  color: VlonColors.gradientTop.withValues(alpha: 0.3),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                plan.name,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: isHighlighted ? Colors.white : VlonColors.textDark,
                ),
              ),
              if (plan.isRecommended) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'MOST POPULAR',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
              if (plan.isCurrent) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: VlonColors.chipBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'CURRENT',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      color: VlonColors.accentPurple,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            plan.tagline,
            style: TextStyle(
              fontSize: 12,
              color: isHighlighted
                  ? Colors.white.withValues(alpha: 0.8)
                  : VlonColors.textGray,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                plan.monthlyPrice != null
                    ? (plan.monthlyPrice == 0
                        ? 'Free'
                        : '₹${plan.monthlyPrice!.toStringAsFixed(0)}')
                    : 'TBD',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: isHighlighted ? Colors.white : VlonColors.textDark,
                ),
              ),
              if (plan.monthlyPrice != null && plan.monthlyPrice! > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4, left: 4),
                  child: Text(
                    '/month',
                    style: TextStyle(
                      fontSize: 12,
                      color: isHighlighted
                          ? Colors.white.withValues(alpha: 0.7)
                          : VlonColors.textGray,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ...plan.features.map((feature) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 16,
                      color: isHighlighted
                          ? Colors.white
                          : VlonColors.accentPurple,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        feature,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isHighlighted
                              ? Colors.white.withValues(alpha: 0.92)
                              : VlonColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isHighlighted ? Colors.white : null,
                gradient: isHighlighted ? null : VlonColors.primaryGradient,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: plan.isCurrent
                      ? null
                      : () {
                          // TODO: handle plan upgrade/purchase flow
                        },
                  child: Center(
                    child: Text(
                      plan.isCurrent ? 'Current Plan' : 'Choose ${plan.name}',
                      style: TextStyle(
                        color: isHighlighted
                            ? VlonColors.accentPurple
                            : Colors.white,
                        fontSize: 13.5,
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
}