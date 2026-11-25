import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../config/home_card_assets.dart';
import '../theme/app_theme.dart';

class SavedGlamItem {
  final String id;
  final String title;
  final String assetPath;
  final String date;
  final int stepCount;
  final int minutes;
  final int productCount;
  final bool hasRoutine;
  final bool isBookmarked;
  final List<String> routineSteps;
  final List<Map<String, String>> products;

  const SavedGlamItem({
    required this.id,
    required this.title,
    required this.assetPath,
    required this.date,
    this.stepCount = 0,
    this.minutes = 
    0,
    this.productCount = 0,
    required this.hasRoutine,
    this.isBookmarked = false,
    this.routineSteps = const [],
    this.products = const [],
  });
}

class SavedGlamsScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<int>? onExploreTap;

  const SavedGlamsScreen({
    super.key,
    required this.onBack,
    this.onExploreTap,
  });

  @override
  State<SavedGlamsScreen> createState() => _SavedGlamsScreenState();
}

/// Backwards compatibility alias
typedef MyGlamsScreen = SavedGlamsScreen;

class _SavedGlamsScreenState extends State<SavedGlamsScreen> {
  String _selectedFilter = 'All';

  // Default state is empty
  final List<SavedGlamItem> _savedGlams = [];

  static const Color _canvas = Color(0xFFF6F3EF);
  static const Color _espresso = Color(0xFF382321);
  static const Color _warmCreamTop = Color(0xFFFCF9F6);
  static const Color _warmCreamBottom = Color(0xFFFAF7F3);
  static const Color _roseTaupe = Color(0xFFA57D77);

  @override
  Widget build(BuildContext context) {
    // Filter items based on selected tab
    final filteredItems = _savedGlams.where((item) {
      if (_selectedFilter == 'With Routine') return item.hasRoutine;
      if (_selectedFilter == 'Bookmarks') return item.isBookmarked && !item.hasRoutine;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: _canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SizedBox(height: 8),

            // Top Navigation Bar matching ScanLookScreen & HomeScreen
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 44,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 0,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          widget.onBack();
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFE7E0),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.90),
                              width: 1.0,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0D382321),
                                blurRadius: 5,
                                offset: Offset(0, 1.5),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              LucideIcons.chevronLeft,
                              size: 20,
                              color: _espresso,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Center(
                      child: Text(
                        'Saved Glams',
                        style: TextStyle(
                          fontSize: 20.5,
                          fontWeight: FontWeight.w800,
                          color: _espresso,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Filter Tabs (only shown when user has saved glams)
            if (_savedGlams.isNotEmpty) ...[
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _buildFilterTab('All', _savedGlams.length),
                    const SizedBox(width: 8),
                    _buildFilterTab('With Routine', _savedGlams.where((g) => g.hasRoutine).length),
                    const SizedBox(width: 8),
                    _buildFilterTab('Bookmarks', _savedGlams.where((g) => g.isBookmarked && !g.hasRoutine).length),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Content Body: Populated Grid vs. Empty State
            Expanded(
              child: filteredItems.isEmpty
                  ? _buildEmptyState()
                  : _buildGrid(filteredItems),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterTab(String label, int count) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentPink : AppColors.pillBg,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.accentPink.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bottomInset = MediaQuery.paddingOf(context).bottom;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(24, 24, 24, bottomInset + 32),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - bottomInset - 56).clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Soft Warm-Cream Clay Pedestal (not an upload box) with 3D Pink Glam Journal
                Container(
                  width: 176,
                  height: 176,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_warmCreamTop, _warmCreamBottom],
                    ),
                    borderRadius: BorderRadius.circular(44),
                    border: Border.all(
                      color: Colors.white,
                      width: 0.96,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1B4A2535),
                        blurRadius: 30,
                        offset: Offset(0, 14.4),
                      ),
                      BoxShadow(
                        color: Color(0x134A2535),
                        blurRadius: 12.8,
                        offset: Offset(0, 5.6),
                      ),
                      BoxShadow(
                        color: Color(0x0C4A2535),
                        blurRadius: 4.8,
                        offset: Offset(0, 1.6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF4A2535).withValues(alpha: 0.14),
                            blurRadius: 18,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        HomeCardAssets.myGlamsBookmarkIcon,
                        height: 112,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                const Text(
                  'No Saved Glams Yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _espresso,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 10),

                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'All your virtual try-ons and unlocked glam routines will live here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: _roseTaupe,
                      height: 1.45,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(height: 36),

                // Milky Rose 30% Velvet Clay CTA matching ScanLookScreen
                _TactileExploreButton(
                  onTap: () => widget.onExploreTap?.call(2),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGrid(List<SavedGlamItem> items) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.72,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _buildGlamCard(item);
      },
    );
  }

  Widget _buildGlamCard(SavedGlamItem item) {
    return GestureDetector(
      onTap: () {
        if (item.hasRoutine) {
          _openRoutineSheet(item);
        } else {
          // Bookmarked look: Prompt to try it on
          _promptTryOn(item);
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.cardBg,
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A351B2E),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Image with Overlays
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      item.assetPath,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                    // Gradient shadow
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 50,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.55),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Top Left Badge
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x15000000),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.hasRoutine ? '💄' : '🔖',
                              style: const TextStyle(fontSize: 10),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              item.hasRoutine ? '${item.stepCount} Steps' : 'Bookmarked',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentPink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Title over image bottom
                    Positioned(
                      bottom: 8,
                      left: 8,
                      right: 8,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(color: Colors.black45, blurRadius: 4),
                              ],
                            ),
                          ),
                          Text(
                            item.date,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom card footer
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.hasRoutine ? '${item.productCount} Products' : 'Not tried yet',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.hasRoutine ? 'Routine' : 'Try On',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentPink,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          LucideIcons.arrowRight,
                          size: 11,
                          color: AppColors.accentPink,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _promptTryOn(SavedGlamItem item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(item.assetPath, width: 80, height: 80, fit: BoxFit.cover),
              ),
              const SizedBox(height: 14),
              Text(
                item.title,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'You bookmarked this look to try on! Ready to see how it looks on your face and get your personalized routine?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.35),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onExploreTap?.call(2);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accentPink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Try It On Now', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _openRoutineSheet(SavedGlamItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.82,
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              // Grab handle
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        item.assetPath,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.stepCount} Steps • ~${item.minutes} Mins • ${item.productCount} Products',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(LucideIcons.x, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
              const Divider(height: 24, thickness: 1, color: AppColors.cardBg),

              // Routine & Products
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    const Text(
                      'Step-by-Step Glam Routine',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Steps
                    ...item.routineSteps.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final text = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                color: AppColors.cardBg,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '$idx',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accentPink,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                text,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 16),

                    const Text(
                      'Recommended Products',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Products list
                    ...item.products.map((prod) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBg),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                color: AppColors.buttonBg,
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Icon(LucideIcons.sparkles, size: 16, color: AppColors.accentPink),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    prod['name'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${prod['brand']} • ${prod['type']}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Primary tactile CTA button in Milky Rose 30% Velvet Clay matching ScanLookScreen.
class _TactileExploreButton extends StatefulWidget {
  final VoidCallback onTap;

  const _TactileExploreButton({required this.onTap});

  @override
  State<_TactileExploreButton> createState() => _TactileExploreButtonState();
}

class _TactileExploreButtonState extends State<_TactileExploreButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    const backgroundGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFF6EFE8),
        Color(0xFFF0E6DE),
      ],
    );

    final shadows = [
      // Subtle 2.4px biscuit clay micro-shelf matching ScanLookScreen secondary buttons
      BoxShadow(
        color: const Color(0xFFD8CABF),
        offset: Offset(0, _isPressed ? 0.9 : 2.4),
        blurRadius: 0,
      ),
      BoxShadow(
        color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.08 : 0.14),
        offset: Offset(0, _isPressed ? 2.0 : 5.0),
        blurRadius: _isPressed ? 4.0 : 10.0,
      ),
      BoxShadow(
        color: const Color(0xFF4A2535).withValues(alpha: _isPressed ? 0.04 : 0.08),
        offset: Offset(0, _isPressed ? 3.0 : 10.0),
        blurRadius: _isPressed ? 6.0 : 18.0,
        spreadRadius: -2,
      ),
      BoxShadow(
        color: Colors.white.withValues(alpha: 0.90),
        offset: const Offset(0, -1.0),
        blurRadius: 1.5,
      ),
    ];

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _isPressed ? 0.965 : 1.0,
        duration: Duration(milliseconds: _isPressed ? 90 : 200),
        curve: _isPressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: Container(
          height: 70,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(35),
            gradient: backgroundGradient,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.85),
              width: 0.8,
            ),
            boxShadow: shadows,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  'Explore Makeup Looks',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF382321),
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              SizedBox(width: 10),
              Icon(
                LucideIcons.arrowRight,
                size: 22,
                color: Color(0xFFC4869A),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
