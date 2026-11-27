import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Concise key-zone highlight shown in the minimal Decoded Look summary.
class DecodedZoneHighlight {
  final String zone;
  final String detail;
  final Color swatch;

  const DecodedZoneHighlight({
    required this.zone,
    required this.detail,
    required this.swatch,
  });
}

/// Complete decoded makeup look payload displayed after scanning.
class DecodedLookResult {
  final String lookTitle;
  final String aestheticTag;
  final String description;
  final List<Color> paletteColors;
  final List<DecodedZoneHighlight> highlights;

  const DecodedLookResult({
    required this.lookTitle,
    required this.aestheticTag,
    required this.description,
    required this.paletteColors,
    required this.highlights,
  });

  /// Default decoded look used until live AI structured output is wired in.
  factory DecodedLookResult.sampleWinterFrost() {
    return const DecodedLookResult(
      lookTitle: 'Winter Frost Glam',
      aestheticTag: 'Editorial Ice & Espresso',
      description:
          'Frosted sky-to-slate eyes with fine silver sparkle, balanced by softly draped dusty-rose cheeks and a glossy 90s espresso-taupe ombré lip.',
      paletteColors: [
        Color(0xFF5FA4D6),
        Color(0xFF3C5E7A),
        Color(0xFFE8F4FA),
        Color(0xFFC98386),
        Color(0xFF4A3126),
        Color(0xFF9E7D68),
      ],
      highlights: [
        DecodedZoneHighlight(
          zone: 'Eyes',
          detail: 'Sky-to-slate halo, silver micro-glitter & wispy lashes',
          swatch: Color(0xFF5FA4D6),
        ),
        DecodedZoneHighlight(
          zone: 'Lips',
          detail: 'Crisp espresso liner into frosted bronze gloss',
          swatch: Color(0xFF4A3126),
        ),
        DecodedZoneHighlight(
          zone: 'Cheeks',
          detail: 'Muted dusty rose draped high toward temples',
          swatch: Color(0xFFC98386),
        ),
        DecodedZoneHighlight(
          zone: 'Base',
          detail: 'Natural skin-first satin with frost tear-duct glow',
          swatch: Color(0xFFE2C1A6),
        ),
      ],
    );
  }
}

/// Full-screen, minimal editorial screen shown after Scan Look completes.
class DecodedLookScreen extends StatefulWidget {
  final String imagePath;
  final DecodedLookResult result;

  const DecodedLookScreen({
    super.key,
    required this.imagePath,
    required this.result,
  });

  /// Pushes [DecodedLookScreen] with a smooth fade-and-slide transition.
  static Future<void> open(
    BuildContext context, {
    required String imagePath,
    DecodedLookResult? result,
  }) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 360),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, _, _) => DecodedLookScreen(
          imagePath: imagePath,
          result: result ?? DecodedLookResult.sampleWinterFrost(),
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  State<DecodedLookScreen> createState() => _DecodedLookScreenState();
}

class _DecodedLookScreenState extends State<DecodedLookScreen> {
  static const Color _canvas = Color(0xFFF6F3EF);
  static const Color _espresso = Color(0xFF382321);
  static const Color _mutedPlum = Color(0xFF8D7484);
  static const Color _accentPink = Color(0xFFE0537E);
  static const Color _creamTop = Color(0xFFF6EFE8);
  static const Color _creamBottom = Color(0xFFF0E6DE);

  bool _isSaved = false;

  void _toggleSave() {
    HapticFeedback.lightImpact();
    setState(() => _isSaved = !_isSaved);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _espresso,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Text(
          _isSaved
              ? 'Saved "${widget.result.lookTitle}" to Saved Glams'
              : 'Removed from Saved Glams',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onTryOnPressed() {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _accentPink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: const Row(
          children: [
            Icon(LucideIcons.wandSparkles, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Ready to try this look on your selfie!',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Minimal Top Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                children: [
                  _HeaderPillButton(
                    icon: LucideIcons.arrowLeft,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE8EE),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.sparkles,
                          size: 13,
                          color: _accentPink,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Decoded Look',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _accentPink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 42),
                ],
              ),
            ),

            // Airy Centered Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  children: [
                    // Circular Uploaded Look Panel
                    _buildCircularLookPanel(),
                    const SizedBox(height: 22),

                    // Subtle Aesthetic Tag
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _creamTop,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: const Color(0xFFE9DDD3)),
                      ),
                      child: Text(
                        widget.result.aestheticTag,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _espresso,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Look Title
                    Text(
                      widget.result.lookTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _espresso,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 2-3 Line Makeup Description
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        widget.result.description,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.8,
                          height: 1.5,
                          color: _mutedPlum,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Minimal Color Palette Dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: widget.result.paletteColors
                          .map(
                            (color) => Container(
                              width: 26,
                              height: 26,
                              margin: const EdgeInsets.symmetric(horizontal: 5),
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x184A2535),
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 26),

                    // Clean Key Zones Summary Card
                    _buildZonesSummaryCard(),
                  ],
                ),
              ),
            ),

            // Bottom Action Bar: Save & Try On
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Row(
                children: [
                  _TactileSaveButton(
                    isSaved: _isSaved,
                    onTap: _toggleSave,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TactileTryOnButton(
                      onTap: _onTryOnPressed,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularLookPanel() {
    return Container(
      width: 184,
      height: 184,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [_creamTop, _creamBottom],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1D4A2535),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
          BoxShadow(
            color: Color(0x104A2535),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.file(
          File(widget.imagePath),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            color: _creamTop,
            child: const Icon(
              LucideIcons.sparkles,
              color: _accentPink,
              size: 40,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildZonesSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFFCF9F6)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEDE2D9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x104A2535),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < widget.result.highlights.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 11),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3EAE3),
                ),
              ),
            Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: widget.result.highlights[i].swatch,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 58,
                  child: Text(
                    widget.result.highlights[i].zone,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: _espresso,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.result.highlights[i].detail,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: _mutedPlum,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderPillButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderPillButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFEDE2D9)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x104A2535),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, size: 19, color: const Color(0xFF382321)),
      ),
    );
  }
}

class _TactileSaveButton extends StatelessWidget {
  final bool isSaved;
  final VoidCallback onTap;

  const _TactileSaveButton({
    required this.isSaved,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const espresso = Color(0xFF382321);
    const accentPink = Color(0xFFE0537E);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isSaved
                ? const [Color(0xFFFDE8EE), Color(0xFFFADCE6)]
                : const [Color(0xFFF6EFE8), Color(0xFFF0E6DE)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(27),
          border: Border.all(
            color: isSaved
                ? accentPink.withValues(alpha: 0.35)
                : const Color(0xFFE5D8CE),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x124A2535),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSaved ? LucideIcons.bookmarkCheck : LucideIcons.bookmark,
              size: 18,
              color: isSaved ? accentPink : espresso,
            ),
            const SizedBox(width: 8),
            Text(
              isSaved ? 'Saved' : 'Save',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: isSaved ? accentPink : espresso,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TactileTryOnButton extends StatelessWidget {
  final VoidCallback onTap;

  const _TactileTryOnButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    const accentPink = Color(0xFFE0537E);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFE65E87), accentPink],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(27),
          boxShadow: [
            BoxShadow(
              color: accentPink.withValues(alpha: 0.34),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.wandSparkles, color: Colors.white, size: 18),
            SizedBox(width: 9),
            Text(
              'Try On',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
