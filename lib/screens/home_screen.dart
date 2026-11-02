import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onScanLookTap;
  final VoidCallback onSavedLooksTap;
  final VoidCallback onSeeAllTap;
  final VoidCallback onProfileTap;

  const HomeScreen({
    super.key,
    required this.onScanLookTap,
    required this.onSavedLooksTap,
    required this.onSeeAllTap,
    required this.onProfileTap,
  });

  static const List<Map<String, String>> _trendingLooks = [
    {'title': 'Clean Girl', 'asset': 'assets/looks/clean_girl.png'},
    {'title': 'Doll Makeup', 'asset': 'assets/looks/doll_makeup.png'},
    {'title': 'Soft Glam', 'asset': 'assets/looks/soft_glam.png'},
    {'title': 'Latte Makeup', 'asset': 'assets/looks/latte_makeup.png'},
  ];

  @override
  Widget build(BuildContext context) {
    const horizontalPadding = 20.0;
    final screenWidth = MediaQuery.of(context).size.width;

    // Responsive carousel card width: ~38% of screen width, clamped
    final cardWidth = (screenWidth * 0.38).clamp(130.0, 170.0);
    // 3:4 portrait aspect ratio
    final cardHeight = cardWidth * 1.28;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),

              // 1. Top Header with Title and Profile Avatar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Your Beauty Studio',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Save, scan, and discover makeup looks',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onProfileTap,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.buttonBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            LucideIcons.user,
                            size: 20,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 2. Feature Action Cards (Saved Looks & Scan a Look)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Saved Looks Card
                      Expanded(
                        child: _buildActionCard(
                          icon: const Icon(
                            LucideIcons.bookmark,
                            color: AppColors.accentPink,
                            size: 28,
                          ),
                          title: 'Saved Looks',
                          subtitle: 'Your personal collection',
                          onTap: onSavedLooksTap,
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Scan a Look Card
                      Expanded(
                        child: _buildActionCard(
                          icon: SizedBox(
                            width: 30,
                            height: 30,
                            child: Stack(
                              alignment: Alignment.center,
                              children: const [
                                Icon(
                                  LucideIcons.scan,
                                  color: AppColors.accentPink,
                                  size: 28,
                                ),
                                Icon(
                                  LucideIcons.image,
                                  color: AppColors.accentPink,
                                  size: 14,
                                ),
                              ],
                            ),
                          ),
                          title: 'Scan a Look',
                          subtitle: 'Turn any makeup photo into a look',
                          onTap: onScanLookTap,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // 3. Trending Looks Section Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Trending Looks',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    GestureDetector(
                      onTap: onSeeAllTap,
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                        child: Text(
                          'See All',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentPink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 4. Trending Looks Carousel
              SizedBox(
                height: cardHeight,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
                  itemCount: _trendingLooks.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final item = _trendingLooks[index];
                    return _buildLookCard(
                      title: item['title']!,
                      assetPath: item['asset']!,
                      width: cardWidth,
                    );
                  },
                ),
              ),

              // Breathing space above floating bottom navbar
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required Widget icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Left Icon
            icon,
            const SizedBox(height: 16),

            // Title row with arrow
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0C351B2E),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      LucideIcons.chevronRight,
                      size: 14,
                      color: AppColors.accentPink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),

            // Subtitle
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLookCard({
    required String title,
    required String assetPath,
    required double width,
  }) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C351B2E),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              assetPath,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
            // Bottom gradient overlay for title legibility
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 55,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.5),
                    ],
                  ),
                ),
              ),
            ),
            // Single title rendered by Flutter (no baked-in text in image)
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  shadows: [
                    Shadow(
                      color: Color(0x66000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
