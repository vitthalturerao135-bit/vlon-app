import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vlon/vlon_colors.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const List<Map<String, String>> _faqs = [
    {
      'q': 'How do I schedule a pickup?',
      'a': 'Tap Pickup from the home screen, choose your address and a time slot, and confirm.',
    },
    {
      'q': 'How is pricing calculated?',
      'a': 'Pricing depends on the service category (Wash & Fold, Dry Clean, etc.) and item count — check the Pricing screen for details.',
    },
    {
      'q': 'Can I cancel or reschedule an order?',
      'a': 'Contact us using the details below and we\'ll help you reschedule or cancel before pickup.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      appBar: AppBar(
        backgroundColor: VlonColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: VlonColors.textDark),
        title: const Text(
          'Help & Support',
          style: TextStyle(
            color: VlonColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: VlonColors.primaryGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Need help?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Reach out and we\'ll get back to you shortly.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Frequently asked questions',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: VlonColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          ..._faqs.map(
            (faq) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: VlonColors.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VlonColors.border),
              ),
              child: ExpansionTile(
                title: Text(
                  faq['q']!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: VlonColors.textDark,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    faq['a']!,
                    style: const TextStyle(
                      color: VlonColors.textGray,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Contact us',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: VlonColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: VlonColors.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VlonColors.border),
            ),
            child: Column(
              children: [
                _contactTile(
                  icon: Icons.call_outlined,
                  label: 'Call us',
                  value: '+91 97669 66021',
                  onTap: () => launchUrl(Uri.parse('tel:+919766966021')),
                ),
                const Divider(height: 1, color: VlonColors.border),
                _contactTile(
                  icon: Icons.chat_outlined,
                  label: 'WhatsApp',
                  value: '+91 97669 66021',
                  onTap: () => launchUrl(
                    Uri.parse('https://wa.me/919766966021'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const Divider(height: 1, color: VlonColors.border),
                _contactTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: 'vitthalturerao@gmail.com',
                  onTap: () =>
                      launchUrl(Uri.parse('mailto:vitthalturerao@gmail.com')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactTile({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: VlonColors.accentPurple, size: 22),
      title: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
          color: VlonColors.textDark,
        ),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(color: VlonColors.textGray, fontSize: 12.5),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: VlonColors.textGray,
        size: 18,
      ),
      onTap: onTap,
    );
  }
}