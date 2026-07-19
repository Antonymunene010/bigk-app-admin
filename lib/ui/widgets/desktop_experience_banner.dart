import 'package:flutter/material.dart';

class DesktopExperienceBanner extends StatefulWidget {
  const DesktopExperienceBanner({super.key});

  @override
  State<DesktopExperienceBanner> createState() => _DesktopExperienceBannerState();
}

class _DesktopExperienceBannerState extends State<DesktopExperienceBanner> {
  bool _visible = true;

  @override
  Widget build(BuildContext context) {
    final bool isCompact = MediaQuery.of(context).size.width < 900;
    if (!_visible || !isCompact) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFFF59E0B), // Warm Amber
            Color(0xFFD97706), // Rich Amber
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            const Icon(
              Icons.computer_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'For the best experience, please use a desktop device.',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  fontFamily: 'SF Pro Text',
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(
                Icons.close_rounded,
                color: Colors.white70,
                size: 18,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () {
                setState(() {
                  _visible = false;
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}
