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

    final isDesktop = MediaQuery.sizeOf(context).width >= 840;
    final horizontalPad = isDesktop ? 28.0 : 20.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EF),
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: isDesktop ? 22 : (widget.onBack != null ? 8 : 14)),
              if (widget.onBack != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: widget.onBack,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFE7E0),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          LucideIcons.arrowLeft,
                          size: 19,
                          color: Color(0xFF382321),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Editorial Header + Search
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Explore Looks',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF382321),
                              letterSpacing: -0.6,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Try on curated looks and follow step-by-step placement guides',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF705853),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    SizedBox(width: 320, child: _buildSearchField()),
                  ],
                )
              else ...[
                const Text(
                  'Explore Looks',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF382321),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Try on curated looks with guided placement',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF705853),
                  ),
                ),
                const SizedBox(height: 14),
                _buildSearchField(),
              ],
              const SizedBox(height: 16),

              // Horizontal Category Filter Pills
              SizedBox(
                height: 40,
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
                              ? const Color(0xFFF09EB7)
                              : const Color(0xFFF6EFE8),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFFBF617E)
                                : const Color(0xFFE4D8CE),
                          ),
                          boxShadow: isSelected
                              ? const [
                                  BoxShadow(
                                    color: Color(0xFFBF617E),
                                    offset: Offset(0, 2),
                                    blurRadius: 0,
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          category,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: const Color(0xFF382321),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // Responsive Grid of Makeup Looks
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 1040
                        ? 4
                        : (constraints.maxWidth >= 660 ? 3 : 2);
                    final spacing = isDesktop ? 16.0 : 14.0;
                    return GridView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.only(bottom: isDesktop ? 28 : 104),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: spacing,
                        mainAxisSpacing: spacing,
                        childAspectRatio: 0.76,
                      ),
                      itemCount: filteredLooks.length,
                      itemBuilder: (context, index) {
                        final look = filteredLooks[index];
                        return _buildGridCard(look);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.onTabSelected != null && !isDesktop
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

  Widget _buildSearchField() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFF6EFE8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE4D8CE)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A382321),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Icon(
            LucideIcons.search,
            size: 18,
            color: Color(0xFF8B736E),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF382321),
              ),
              decoration: const InputDecoration(
                hintText: 'Search makeup looks...',
                hintStyle: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF8B736E),
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() {});
              },
              child: const Icon(
                Icons.close_rounded,
                size: 18,
                color: Color(0xFF8B736E),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGridCard(_ExploreLookEntry entry) {
    final spec = entry.spec;
    return GestureDetector(
      onTap: () => _onTapLook(entry),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFD8CABF),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14382321),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.only(bottom: 3),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF6EFE8),
                Color(0xFFF0E6DE),
              ],
            ),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.78),
              width: 1.0,
            ),
          ),
          padding: const EdgeInsets.all(6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        entry.asset,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: spec != null
                                ? const Color(0xCC382321)
                                : const Color(0xD9F6EFE8),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            spec != null
                                ? '${spec.steps.length}-Step Guide'
                                : entry.category,
                            style: TextStyle(
                              color: spec != null
                                  ? const Color(0xFFF09EB7)
                                  : const Color(0xFF382321),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 6, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF382321),
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            spec != null ? '${entry.category} · Try On' : entry.category,
                            style: const TextStyle(
                              color: Color(0xFF705853),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 16,
                      color: Color(0xFFD96B8A),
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

