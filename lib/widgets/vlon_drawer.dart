import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vlon/screens/profile_screen.dart';
import 'package:vlon/screens/orders_screen.dart';
import 'package:vlon/screens/addressmanagement_screen.dart';
import 'package:vlon/screens/membership_screen.dart';
import 'package:vlon/screens/help_screen.dart';
import 'package:vlon/screens/about_screen.dart';
import 'package:vlon/screens/login_screen.dart';
import 'package:vlon/services/user_service.dart';
import 'package:vlon/vlon_colors.dart';

class VlonDrawer extends StatefulWidget {
  const VlonDrawer({super.key});

  @override
  State<VlonDrawer> createState() => _VlonDrawerState();
}

class _VlonDrawerState extends State<VlonDrawer> {
  final UserService _userService = UserService();
  String _name = '';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final profile = await _userService.getUserProfile(uid);
    if (!mounted) return;
    setState(() {
      _name = profile?['name'] as String? ?? '';
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: VlonColors.cardBg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: const BoxDecoration(
                gradient: VlonColors.primaryGradient,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    child: Text(
                      _loaded && _name.isNotEmpty ? _name[0].toUpperCase() : '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _loaded ? _name : '',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'View profile',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _drawerItem(Icons.person_outline, 'Profile', () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()));
            }),
            _drawerItem(Icons.receipt_long_outlined, 'My orders', () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const OrdersScreen()));
            }),
            _drawerItem(Icons.location_on_outlined, 'Addresses', () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => const AddressManagementScreen()));
            }),
            _drawerItem(Icons.card_membership_outlined, 'Membership', () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const MembershipScreen()));
            }),
            _drawerItem(Icons.help_outline, 'Help and support', () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const HelpScreen()));
            }),
            _drawerItem(Icons.info_outline, 'About VLON', () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AboutScreen()));
            }),
            const Spacer(),
            Divider(color: VlonColors.border, height: 1),
            _drawerItem(
              Icons.logout,
              'Logout',
              () async {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
              isDestructive: true,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    final color = isDestructive ? Colors.red : VlonColors.textDark;
    return ListTile(
      leading: Icon(icon, color: isDestructive ? Colors.red : VlonColors.textGray, size: 22),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      onTap: onTap,
    );
  }
}