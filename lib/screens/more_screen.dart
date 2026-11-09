import 'package:flutter/material.dart';
import 'package:vlon/vlon_colors.dart';

// ---------------------------------------------------------------------------
// Data model for a single row — kept separate from the row-building widget.
// ---------------------------------------------------------------------------
class MoreMenuItem {
  final String label;
  final IconData icon;
  final String? trailingText; // e.g. app version, current language
  final VoidCallback? onTap;
  final Color? iconColor;

  const MoreMenuItem({
    required this.label,
    required this.icon,
    this.trailingText,
    this.onTap,
    this.iconColor,
  });
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  _buildSectionLabel('Preferences'),
                  const SizedBox(height: 10),
                  _buildMenuGroup([
                    const MoreMenuItem(
                      label: 'Language',
                      icon: Icons.language_outlined,
                      trailingText: 'English',
                    ),
                    const MoreMenuItem(
                      label: 'App Notifications',
                      icon: Icons.notifications_none_outlined,
                    ),
                    const MoreMenuItem(
                      label: 'Theme',
                      icon: Icons.dark_mode_outlined,
                      trailingText: 'Light',
                    ),
                  ]),
                  const SizedBox(height: 22),
                  _buildSectionLabel('About'),
                  const SizedBox(height: 10),
                  _buildMenuGroup([
                    const MoreMenuItem(
                      label: 'Terms of Service',
                      icon: Icons.description_outlined,
                    ),
                    const MoreMenuItem(
                      label: 'Privacy Policy',
                      icon: Icons.privacy_tip_outlined,
                    ),
                    const MoreMenuItem(
                      label: 'About VLON',
                      icon: Icons.info_outline,
                      trailingText: 'v1.0.0',
                    ),
                  ]),
                  const SizedBox(height: 22),
                  _buildSectionLabel('Community'),
                  const SizedBox(height: 10),
                  _buildMenuGroup([
                    const MoreMenuItem(
                      label: 'Rate VLON',
                      icon: Icons.star_border_outlined,
                    ),
                    const MoreMenuItem(
                      label: 'Share with a friend',
                      icon: Icons.share_outlined,
                    ),
                  ]),
                  const SizedBox(height: 22),
                  _buildMenuGroup([
                    MoreMenuItem(
                      label: 'Delete Account',
                      icon: Icons.delete_outline,
                      iconColor: const Color(0xFFDC2626),
                      onTap: () {
                        // TODO: confirm + delete account flow
                      },
                    ),
                  ], isDestructiveGroup: true),
                ],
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
            'More',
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
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: VlonColors.textGray,
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildMenuGroup(List<MoreMenuItem> items,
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
                  if (item.trailingText != null) ...[
                    Text(
                      item.trailingText!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: VlonColors.textGray,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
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