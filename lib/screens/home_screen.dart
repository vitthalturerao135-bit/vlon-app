import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vlon/screens/bookingsdetails_screen.dart';
import 'package:vlon/screens/orders_screen.dart';
import 'package:vlon/screens/addressmanagement_screen.dart';
import 'package:vlon/screens/schedule_screen.dart';
import 'package:vlon/screens/profile_screen.dart';
import 'package:vlon/screens/pricing_screen.dart';
import 'package:vlon/screens/membership_screen.dart';
import 'package:vlon/screens/repeat_screen.dart';
import 'package:vlon/screens/more_screen.dart';
import 'package:vlon/services/pricing_service.dart';
import 'package:vlon/services/user_service.dart';
import 'package:vlon/widgets/vlon_drawer.dart';
import 'package:vlon/vlon_colors.dart';

// ---------------------------------------------------------------------------
// Simple data models — kept separate from widgets so this screen can later
// be wired to a real API/repository without touching UI code.
// ---------------------------------------------------------------------------
class QuickAction {
  final String label;
  final IconData icon;
  const QuickAction(this.label, this.icon);
}

class ServiceItem {
  final String name;
  final double? price; // null until pricing is finalized
  final IconData icon; // fallback when the image is missing
  final String? imageAsset; // e.g. 'assets/services/wash_fold.png'
  const ServiceItem(this.name, this.icon, {this.price, this.imageAsset});
}

class PromoSlide {
  final String title;
  final String subtitle;
  final String cta;
  const PromoSlide(this.title, this.subtitle, this.cta);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedNavIndex = 0;
  int _promoIndex = 0;
  // Virtual PageView starts deep into a large range so the user can swipe
  // left from slide 0 and still land on a valid (wrapped) page — this is
  // what makes the loop feel infinite in both directions.
  static const int _promoVirtualStart = 5000;
  late final PageController _promoController =
      PageController(initialPage: _promoVirtualStart);
  Timer? _promoAutoSlideTimer;

  // --- Search -------------------------------------------------------------
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // --- Live pricing (wired to Firestore) --------------------------------
  final PricingService _pricingService = PricingService();
  Map<String, double> _servicePrices = {};

  // --- Live user greeting (wired to Firestore) ---------------------------
  final UserService _userService = UserService();
  String _userName = '';
  bool _nameLoaded = false;

  final List<QuickAction> _quickActions = const [
    QuickAction('Pickup', Icons.local_shipping_outlined),
    QuickAction('Repeat', Icons.refresh),
    QuickAction('Membership', Icons.card_membership_outlined),
    QuickAction('Pricing', Icons.sell_outlined),
    QuickAction('More', Icons.grid_view_outlined),
  ];

  final List<PromoSlide> _promoSlides = const [
    PromoSlide('Express delivery', 'Pickup in 30 minutes', 'Schedule now'),
    PromoSlide('First order free', 'Try wash and fold today', 'Book now'),
    PromoSlide('Refer and earn', 'Get ₹100 per friend', 'Invite now'),
  ];

  // Images live in assets/services/ (declared in pubspec.yaml). If a file is
  // missing or the name is wrong, the icon is shown instead — no crash.
  final List<ServiceItem> _featuredServices = const [
    ServiceItem(
      'Wash & Fold',
      Icons.local_laundry_service_outlined,
      imageAsset: 'assets/services/wash_fold.png',
    ),
    ServiceItem(
      'Dry Clean',
      Icons.dry_cleaning_outlined,
      imageAsset: 'assets/services/dry_clean.png',
    ),
    ServiceItem(
      'Iron Only',
      Icons.iron_outlined,
      imageAsset: 'assets/services/iron_only.png',
    ),
    ServiceItem(
      'Steam Press',
      Icons.local_fire_department_outlined,
      imageAsset: 'assets/services/steam_press.png',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadServicePrices();
    _loadUserName();
    _startPromoAutoSlide();
  }

  // Advances the promo carousel to the next slide every 2 seconds. With the
  // virtual page range (see _promoVirtualStart), "next" always just means
  // +1 — no wrap-around jump is ever needed, so the loop is seamless.
  void _startPromoAutoSlide() {
    _promoAutoSlideTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!_promoController.hasClients) return;
      final currentPage =
          _promoController.page?.round() ?? _promoController.initialPage;
      _promoController.animateToPage(
        currentPage + 1,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _promoAutoSlideTimer?.cancel();
    _promoController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Fetches pricing categories from Firestore and maps each category title
  // (lowercased) -> price of its first item, same "representative price"
  // simplification used in BookingScreen.
  Future<void> _loadServicePrices() async {
    final snapshot = await _pricingService.getPricingCategories().first;
    final prices = <String, double>{};
    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final title = data['title'] as String?;
      final items = data['items'] as List?;
      if (title == null || items == null || items.isEmpty) continue;
      final firstItem = items.first as Map<String, dynamic>;
      final price = (firstItem['price'] as num?)?.toDouble();
      if (price != null) prices[title.toLowerCase()] = price;
    }
    if (!mounted) return;
    setState(() {
      _servicePrices = prices;
    });
  }

  // Case-insensitive lookup so local labels like "Wash & fold" still match
  // Firestore's "Wash & Fold" title.
  double? _priceFor(String serviceName) =>
      _servicePrices[serviceName.toLowerCase()];

  // Fetches the current user's name from Firestore (via UserService) for
  // the greeting shown at the top of the screen.
  Future<void> _loadUserName() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final profile = await _userService.getUserProfile(uid);
    if (!mounted) return;
    setState(() {
      _userName = profile?['name'] as String? ?? '';
      _nameLoaded = true;
    });
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  // Services whose name contains the typed text (case-insensitive).
  List<ServiceItem> get _searchResults {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return _featuredServices
        .where((s) => s.name.toLowerCase().contains(q))
        .toList();
  }

  // Opens BookingScreen for a service, and resets the search box so it is
  // clean when the user comes back.
  void _openService(ServiceItem service) {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    setState(() => _searchQuery = '');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookingScreen(initialCategory: service.name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      drawer: const VlonDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(),
              const SizedBox(height: 12),
              _buildGreeting(),
              const SizedBox(height: 18),
              _buildSearchBar(),
              _buildSearchResults(),
              const SizedBox(height: 24),
              _buildSectionHeader('Quick actions'),
              const SizedBox(height: 12),
              _buildQuickActionsGrid(),
              const SizedBox(height: 24),
              _buildPromoCarousel(),
              const SizedBox(height: 24),
              _buildSectionHeader('Featured services'),
              const SizedBox(height: 12),
              _buildFeaturedServicesGrid(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ---------------------------------------------------------------------
  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Builder(
          builder: (context) => GestureDetector(
            onTap: () => Scaffold.of(context).openDrawer(),
            child: Icon(Icons.menu, color: VlonColors.textDark, size: 24),
          ),
        ),
        const Text(
          'VLON',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: VlonColors.textDark,
            letterSpacing: 0.5,
          ),
        ),
        Row(
          children: [
            // Favorites: not wired yet (planned for after launch).
            Icon(Icons.favorite_border, color: VlonColors.textDark, size: 22),
            const SizedBox(width: 14),
            // Bag opens My Orders (VLON has no cart — booking is direct).
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const OrdersScreen()),
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                color: VlonColors.textDark,
                size: 22,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Greeting shown just under the top bar — "Good morning, Shree 👋".
  // Stays blank (reserved height, no layout jump) until the name loads.
  Widget _buildGreeting() {
    if (!_nameLoaded) {
      return const SizedBox(height: 22);
    }
    return Text(
      '${_getGreeting()}, $_userName 👋',
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: VlonColors.textDark,
      ),
    );
  }

  // Real search field: filters services by name as the user types.
  Widget _buildSearchBar() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: VlonColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: VlonColors.textGray, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 13, color: VlonColors.textDark),
              decoration: const InputDecoration(
                hintText: 'Search services',
                hintStyle: TextStyle(fontSize: 13, color: VlonColors.textGray),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              child: const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(
                  Icons.close,
                  color: VlonColors.textGray,
                  size: 18,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Result list shown right under the search bar while the user is typing.
  Widget _buildSearchResults() {
    if (_searchQuery.trim().isEmpty) return const SizedBox.shrink();

    final results = _searchResults;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: VlonColors.border),
      ),
      child: results.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No service found',
                style: TextStyle(fontSize: 13, color: VlonColors.textGray),
              ),
            )
          : Column(
              children: results.map((service) {
                final price = _priceFor(service.name);
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _openService(service),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          service.icon,
                          color: VlonColors.accentPurple,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            service.name,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: VlonColors.textDark,
                            ),
                          ),
                        ),
                        if (price != null)
                          Text(
                            '₹${price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: VlonColors.textDark,
                            ),
                          ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: VlonColors.textGray,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: VlonColors.textDark,
          ),
        ),
        const Text(
          'See all',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: VlonColors.accentPurple,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionsGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _quickActions.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.2,
      ),
      itemBuilder: (context, index) {
        final action = _quickActions[index];
        return GestureDetector(
          onTap: () => _handleQuickActionTap(context, action.label),
          child: Container(
            decoration: BoxDecoration(
              color: VlonColors.chipBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(action.icon, color: VlonColors.accentPurple, size: 18),
                const SizedBox(height: 4),
                Text(
                  action.label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: VlonColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Central place for quick-action routing.
  void _handleQuickActionTap(BuildContext context, String label) {
    switch (label) {
      case 'Pickup':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const BookingScreen()),
        );
        break;
      case 'Addresses':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AddressManagementScreen(),
          ),
        );
        break;
      case 'Pricing':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PricingScreen()),
        );
        break;
      case 'Membership':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MembershipScreen()),
        );
        break;
      case 'Repeat':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const RepeatScreen()),
        );
        break;
      case 'More':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MoreScreen()),
        );
        break;
    }
  }

  Widget _buildPromoCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 130,
          child: PageView.builder(
            controller: _promoController,
            // No itemCount → effectively infinite; onPageChanged below maps
            // the virtual page back to a real slide index via modulo.
            onPageChanged: (index) =>
                setState(() => _promoIndex = index % _promoSlides.length),
            itemBuilder: (context, index) {
              final slide = _promoSlides[index % _promoSlides.length];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: VlonColors.primaryGradient,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      slide.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      slide.subtitle,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BookingScreen(),
                        ),
                      ),
                      child: Text(
                        slide.cta,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_promoSlides.length, (index) {
            final isActive = index == _promoIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 6,
              width: isActive ? 18 : 6,
              decoration: BoxDecoration(
                color: isActive ? VlonColors.accentPurple : VlonColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  // Service image (from assets) with automatic icon fallback.
  Widget _buildServiceVisual(ServiceItem service) {
    final fallbackIcon = Center(
      child: Icon(
        service.icon,
        color: VlonColors.accentPurple,
        size: 38,
      ),
    );

    final asset = service.imageAsset;
    if (asset == null) return fallbackIcon;

    return Image.asset(
      asset,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) => fallbackIcon,
    );
  }

  Widget _buildFeaturedServicesGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _featuredServices.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.82,
      ),
      itemBuilder: (context, index) {
        final service = _featuredServices[index];
        // Live price from Firestore (null while loading or if no matching
        // category title is found).
        final livePrice = _priceFor(service.name);
        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  BookingScreen(initialCategory: service.name),
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: VlonColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: VlonColors.border),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      color: VlonColors.chipBg,
                      child: _buildServiceVisual(service),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  service.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: VlonColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: livePrice != null
                      ? MainAxisAlignment.spaceBetween
                      : MainAxisAlignment.end,
                  children: [
                    if (livePrice != null)
                      Text(
                        '₹${livePrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: VlonColors.textDark,
                        ),
                      ),
                    // Favorites: not wired yet (planned for after launch).
                    const Icon(
                      Icons.favorite_border,
                      size: 18,
                      color: VlonColors.textGray,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomNav() {
    final items = [
      (Icons.home_filled, 'Home'),
      (Icons.receipt_long_outlined, 'Orders'),
      (Icons.calendar_today_outlined, 'Schedule'),
      (Icons.person_outline, 'Profile'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (index) {
          final isSelected = index == _selectedNavIndex;
          final (icon, label) = items[index];
          return GestureDetector(
            onTap: () {
              setState(() => _selectedNavIndex = index);
              if (label == 'Orders') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const OrdersScreen(),
                  ),
                );
              } else if (label == 'Schedule') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ScheduleScreen(),
                  ),
                );
              } else if (label == 'Profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProfileScreen(),
                  ),
                );
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: isSelected
                      ? VlonColors.accentPurple
                      : VlonColors.textGray,
                  size: 24,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? VlonColors.accentPurple
                        : VlonColors.textGray,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}