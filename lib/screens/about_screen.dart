import 'package:flutter/material.dart';
import 'package:vlon/vlon_colors.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      appBar: AppBar(
        backgroundColor: VlonColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: VlonColors.textDark),
        title: const Text(
          'About VLON',
          style: TextStyle(
            color: VlonColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  gradient: VlonColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_laundry_service_outlined,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'VLON',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: VlonColors.textDark,
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(
              child: Text(
                'Version 1.0.0',
                style: TextStyle(color: VlonColors.textGray, fontSize: 12.5),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'VLON is a laundry pickup and delivery service built for busy '
              'professionals — schedule a pickup, we handle the rest, and '
              'your clothes come back clean and on time.',
              style: TextStyle(
                color: VlonColors.textDark,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            const Divider(color: VlonColors.border),
            const SizedBox(height: 12),
            _infoRow('Terms of Service'),
            _infoRow('Privacy Policy'),
            _infoRow('Contact Us'),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: VlonColors.textDark,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: VlonColors.textGray,
            size: 18,
          ),
        ],
      ),
    );
  }
}