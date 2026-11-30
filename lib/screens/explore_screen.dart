import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../features/explore_looks/data/explore_looks_catalog.dart';
import '../features/explore_looks/models/explore_look_models.dart';
import '../features/explore_looks/screens/explore_try_on_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';

class ExploreScreen extends StatefulWidget {
  final ValueChanged<String>? onLookSelected;
  final VoidCallback? onBack;
  final ValueChanged<int>? onTabSelected;

  const ExploreScreen({
    super.key,
    this.onLookSelected,
    this.onBack,
    this.onTabSelected,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreLookEntry {
  final String title;
  final String asset;
  final String category;
  final ExploreLookSpec? spec;

  const _ExploreLookEntry({
    required this.title,
    required this.asset,
    required this.category,
    this.spec,
  });
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _selectedCategory = 'All';
  final TextEditingController _searchController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  final List<String> _categories = const [
    'All',
    'Natural',
    'Doll',
    'Baddie',
    'Glam',
  ];

  late final List<_ExploreLookEntry> _allLooks = [
    ...ExploreLooksCatalog.allLooks.map(
      (spec) => _ExploreLookEntry(
        title: spec.title,
        asset: spec.coverAsset,
        category: spec.category,
        spec: spec,
      ),
    ),
    const _ExploreLookEntry(
      title: 'Clean Girl',
      asset: 'assets/looks/clean_girl.png',
      category: 'Natural',
    ),
    const _ExploreLookEntry(
      title: 'Doll Makeup',
      asset: 'assets/looks/doll_makeup.png',
      category: 'Doll',
    ),
    const _ExploreLookEntry(
      title: 'Soft Glam',
      asset: 'assets/looks/soft_glam.png',
      category: 'Glam',
    ),
    const _ExploreLookEntry(
      title: 'Latte Makeup',
      asset: 'assets/looks/latte_makeup.png',
      category: 'Baddie',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onTapLook(_ExploreLookEntry entry) async {
    if (entry.spec == null) {
      widget.onLookSelected?.call(entry.title);
      return;
    }

    final spec = entry.spec!;
    final source = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF6EFE8),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8CABF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  spec.title,
                  style: const TextStyle(
                    color: Color(0xFF382321),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${spec.steps.length}-step guided try-on & placement animation',
                  style: const TextStyle(
                    color: Color(0xFF705853),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 18),
                _SheetActionButton(
                  icon: LucideIcons.camera,
                  label: 'Take a Selfie',
                  isPrimary: true,
                  onTap: () => Navigator.of(ctx).pop('camera'),
                ),
                const SizedBox(height: 10),
                _SheetActionButton(
                  icon: LucideIcons.image,
                  label: 'Choose from Gallery',
                  onTap: () => Navigator.of(ctx).pop('gallery'),
                ),
                const SizedBox(height: 10),
                _SheetActionButton(
                  icon: LucideIcons.sparkles,
                  label: 'Try with Demo Model',
                  onTap: () => Navigator.of(ctx).pop('demo'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null || !mounted) return;

    Uint8List? beforeBytes;
    try {
      if (source == 'camera') {
        final file = await _picker.pickImage(
          source: ImageSource.camera,
          preferredCameraDevice: CameraDevice.front,
          imageQuality: 92,
        );
        if (file != null) beforeBytes = await file.readAsBytes();
      } else if (source == 'gallery') {
        final file = await _picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 92,
        );
        if (file != null) beforeBytes = await file.readAsBytes();
      } else if (source == 'demo') {
        final data = await rootBundle.load('assets/looks/model_selfie.png');
        beforeBytes = data.buffer.asUint8List();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load photo: $e')),
      );
      return;
    }

    if (beforeBytes == null || !mounted) return;
    await ExploreTryOnScreen.open(
      context,
      beforeBytes: beforeBytes,
      spec: spec,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredLooks = _allLooks.where((look) {
      final matchesCategory =
          _selectedCategory == 'All' || look.category == _selectedCategory;
      final query = _searchController.text.trim().toLowerCase();
      final matchesQuery =
          query.isEmpty || look.title.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: widget.onBack != null ? 8 : 16),
              if (widget.onBack != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: widget.onBack,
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
                          LucideIcons.arrowLeft,
                          size: 20,
                          color: AppColors.accentPink,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              // Search Input Field
              Container(
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.pillBg,
                  borderRadius: BorderRadius.circular(26),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.search,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Search makeup looks...',
                          hintStyle: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Horizontal Category Filter Pills
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _categories.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    final isSelected = _selectedCategory == category;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.pillActiveBg
                              : AppColors.pillBg,
                          borderRadius: BorderRadius.circular(19),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          category,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                            color:
                                isSelected ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // 2-Column Grid of Makeup Looks
              Expanded(
                child: GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 100),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.82,
                  ),
                  itemCount: filteredLooks.length,
                  itemBuilder: (context, index) {
                    final look = filteredLooks[index];
                    return _buildGridCard(look);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.onTabSelected != null
          ? BeautyBottomNavBar(
              selectedIndex: 2,
              onTabSelected: (index) {
                widget.onBack?.call();
                widget.onTabSelected?.call(index);
              },
            )
          : null,
    );
  }

  Widget _buildGridCard(_ExploreLookEntry entry) {
    final spec = entry.spec;
    return GestureDetector(
      onTap: () => _onTapLook(entry),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A351B2E),
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                entry.asset,
                fit: BoxFit.cover,
              ),
              if (spec != null)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xCC382321),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${spec.steps.length} Steps',
                      style: const TextStyle(
                        color: Color(0xFFF09EB7),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 78,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.42),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 14,
                left: 14,
                right: 14,
                child: Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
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
      ),
    );
  }
}

class _SheetActionButton extends StatelessWidget {
  const _SheetActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: isPrimary ? const Color(0xFFF09EB7) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPrimary
                ? const Color(0xFFBF617E)
                : const Color(0xFFD8CABF),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: const Color(0xFF382321)),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF382321),
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

