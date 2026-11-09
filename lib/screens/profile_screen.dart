import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/services/user_service.dart';
import 'package:vlon/screens/login_screen.dart';

// ---------------------------------------------------------------------------
// Data model for a single menu row — keeps the list data separate from the
// row-building widget code below.
// ---------------------------------------------------------------------------
class ProfileMenuItem {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Color? iconColor;

  const ProfileMenuItem({
    required this.label,
    required this.icon,
    this.onTap,
    this.iconColor,
  });
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserService _userService = UserService();
  bool _isLoadingProfile = true;
  String _name = '';
  String _phone = '';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isLoadingProfile = false);
      return;
    }
    final data = await _userService.getUserProfile(uid);
    if (!mounted) return;
    setState(() {
      _name = (data?['name'] as String?) ?? '';
      _phone = (data?['phone'] as String?) ?? '';
      _email = (data?['email'] as String?) ?? '';
      _isLoadingProfile = false;
    });
  }

  Future<void> _openEditProfileDialog() async {
    final nameController = TextEditingController(text: _name);
    final phoneController = TextEditingController(text: _phone);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved != true) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await _userService.saveUserProfile(
      uid: uid,
      name: nameController.text.trim(),
      email: _email,
      phone: phoneController.text.trim(),
    );

    if (!mounted) return;
    setState(() {
      _name = nameController.text.trim();
      _phone = phoneController.text.trim();
    });
  }

  Future<void> _handleSignOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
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
                    _buildProfileHeader(),
                    const SizedBox(height: 24),
                    _buildSectionLabel('Account'),
                    const SizedBox(height: 10),
                    _buildMenuGroup([
                      ProfileMenuItem(
                        label: 'Edit profile',
                        icon: Icons.edit_outlined,
                        onTap: _openEditProfileDialog,
                      ),
                      ProfileMenuItem(
                        label: 'Wallet',
                        icon: Icons.account_balance_wallet_outlined,
                        onTap: () {
                          // TODO: navigate to wallet screen
                        },
                      ),
                      ProfileMenuItem(
                        label: 'Refer and earn',
                        icon: Icons.card_giftcard_outlined,
                        onTap: () {
                          // TODO: navigate to refer and earn screen
                        },
                      ),
                    ]),
                    const SizedBox(height: 22),
                    _buildSectionLabel('Preferences'),
                    const SizedBox(height: 10),
                    _buildMenuGroup([
                      ProfileMenuItem(
                        label: 'Notifications',
                        icon: Icons.notifications_none_outlined,
                        onTap: () {
                          // TODO: navigate to notification settings
                        },
                      ),
                      ProfileMenuItem(
                        label: 'Saved payment methods',
                        icon: Icons.credit_card_outlined,
                        onTap: () {
                          // TODO: navigate to saved payment methods screen
                        },
                      ),
                    ]),
                    const SizedBox(height: 22),
                    _buildMenuGroup([
                      ProfileMenuItem(
                        label: 'Sign Out',
                        icon: Icons.logout,
                        iconColor: const Color(0xFFDC2626),
                        onTap: _handleSignOut,
                      ),
                    ], isDestructiveGroup: true),
                  ],
                ),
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
            'Profile',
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

  Widget _buildProfileHeader() {
    final displayName = _isLoadingProfile
        ? '...'
        : (_name.isNotEmpty ? _name : 'Add your name');

    return GestureDetector(
      onTap: _isLoadingProfile ? null : _openEditProfileDialog,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: VlonColors.primaryGradient,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'VLON Member',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white70),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: VlonColors.textGray,
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildMenuGroup(List<ProfileMenuItem> items,
      {bool isDestructiveGroup = false}) {
    return Container(
      decoration: BoxDecoration(
        color: VlonColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VlonColors.border),
      ),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isLast = index == items.length - 1;
          return InkWell(
            borderRadius: BorderRadius.vertical(
              top: index == 0 ? const Radius.circular(16) : Radius.zero,
              bottom: isLast ? const Radius.circular(16) : Radius.zero,
            ),
            onTap: item.onTap,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: isLast
                    ? null
                    : const Border(
                        bottom:
                            BorderSide(color: VlonColors.border, width: 1),
                      ),
              ),
              child: Row(
                children: [
                  Icon(
                    item.icon,
                    size: 20,
                    color: item.iconColor ?? VlonColors.accentPurple,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: item.iconColor ?? VlonColors.textDark,
                      ),
                    ),
                  ),
                  if (!isDestructiveGroup)
                    const Icon(Icons.chevron_right,
                        size: 18, color: VlonColors.textGray),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}