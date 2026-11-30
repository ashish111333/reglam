import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../config/home_card_assets.dart';
import '../features/glam_routine/screens/glam_routine_screen.dart';
import '../services/local_glam_store.dart';

Widget _buildStoredImage(String path, {required BoxFit fit}) {
  if (path.startsWith('data:image/')) {
    final comma = path.indexOf(',');
    if (comma > 0) {
      return Image.memory(
        base64Decode(path.substring(comma + 1)),
        fit: fit,
        gaplessPlayback: true,
      );
    }
  }
  return Image.file(File(path), fit: fit);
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
  static const Color _canvas = Color(0xFFF6F3EF);
  static const Color _espresso = Color(0xFF382321);
  static const Color _warmCreamTop = Color(0xFFF6EFE8);
  static const Color _warmCreamBottom = Color(0xFFF0E6DE);
  static const Color _accentPink = Color(0xFFE0537E);
  static const Color _roseTaupe = Color(0xFFA57D77);

  List<SavedGlamEntry> _entries = const [];

  @override
  void initState() {
    super.initState();
    LocalGlamStore.instance.version.addListener(_refreshEntries);
    _refreshEntries();
  }

  @override
  void dispose() {
    LocalGlamStore.instance.version.removeListener(_refreshEntries);
    super.dispose();
  }

  Future<void> _refreshEntries() async {
    final loaded = await LocalGlamStore.instance.loadEntries();
    if (!mounted) return;
    setState(() {
      _entries = loaded;
    });
  }

  Future<void> _openRoutine(SavedGlamEntry entry) async {
    HapticFeedback.lightImpact();
    final afterBytes = await entry.readAfterBytes();
    if (afterBytes == null || !mounted) return;
    final beforeBytes = (await entry.readBeforeBytes()) ?? afterBytes;
    if (!mounted) return;

    await GlamRoutineScreen.open(
      context,
      beforeBytes: beforeBytes,
      afterBytes: afterBytes,
      nbMakeupPrompt: entry.nbMakeupPrompt,
      lookName: entry.lookTitle,
      calibration: entry.calibration,
      initialPlan: entry.routinePlan,
      savedEntryId: entry.id,
      initialProductsByStep: entry.productsByStep,
    );
  }

  void _openRecentTryOnViewer(SavedGlamEntry entry) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (ctx) => _LocalTryOnViewerScreen(
          entry: entry,
          onOpenRoutine: () {
            Navigator.of(ctx).pop();
            _openRoutine(entry);
          },
          onDelete: () async {
            Navigator.of(ctx).pop();
            await LocalGlamStore.instance.deleteEntry(entry.id);
          },
        ),
      ),
    );
  }

  Future<void> _confirmDelete(SavedGlamEntry entry) async {
    HapticFeedback.lightImpact();
    await LocalGlamStore.instance.deleteEntry(entry.id);
  }

  String _formatRelativeDate(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.month}/${dt.day}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SizedBox(height: 8),
            // Top Navigation Bar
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
            const SizedBox(height: 12),

            Expanded(
              child: _entries.isEmpty
                  ? _buildEmptyState()
                  : _buildPopulatedContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopulatedContent() {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator(
      color: _accentPink,
      onRefresh: _refreshEntries,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(0, 4, 0, bottomInset + 100),
        children: [
          // 1. Top Section: RECENTS (All Try-On Images Stored Locally)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Text(
                  'Recents',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _espresso,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_entries.length}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: _accentPink,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Saved on device',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _espresso.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 208,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _entries.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final entry = _entries[index];
                return _RecentTryOnTile(
                  entry: entry,
                  dateLabel: _formatRelativeDate(entry.createdAt),
                  onTap: () => _openRecentTryOnViewer(entry),
                );
              },
            ),
          ),

          const SizedBox(height: 26),

          // 2. Routines Section (All Saved Step-by-Step Routines Stored Locally)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Text(
                  'Routines',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _espresso,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_entries.length}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: _accentPink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                for (var i = 0; i < _entries.length; i++) ...[
                  _SavedRoutineCard(
                    entry: _entries[i],
                    dateLabel: _formatRelativeDate(_entries[i].createdAt),
                    onTap: () => _openRoutine(_entries[i]),
                    onDelete: () => _confirmDelete(_entries[i]),
                  ),
                  if (i < _entries.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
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
              minHeight:
                  (constraints.maxHeight - bottomInset - 56).clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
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
                        height: 106.4,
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
                const Text(
                  'Your try-ons & routines live here.',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: _roseTaupe,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 36),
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
}

class _RecentTryOnTile extends StatelessWidget {
  final SavedGlamEntry entry;
  final String dateLabel;
  final VoidCallback onTap;

  const _RecentTryOnTile({
    required this.entry,
    required this.dateLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 148,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF6EFE8), Color(0xFFF0E6DE)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 1.0),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFFD8CABF),
              offset: Offset(0, 2.0),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Color(0x134A2535),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildStoredImage(entry.afterImagePath, fit: BoxFit.cover),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.62),
                      ],
                      stops: const [0.48, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.52),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    dateLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Text(
                  entry.lookTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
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

class _SavedRoutineCard extends StatelessWidget {
  final SavedGlamEntry entry;
  final String dateLabel;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _SavedRoutineCard({
    required this.entry,
    required this.dateLabel,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final steps = entry.routinePlan.steps;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF6EFE8), Color(0xFFF0E6DE)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 1.0),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFFD8CABF),
              offset: Offset(0, 2.0),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Color(0x134A2535),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 68,
                height: 82,
                child: _buildStoredImage(entry.afterImagePath, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDECEF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${steps.length} Steps',
                          style: const TextStyle(
                            color: Color(0xFFE0537E),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        dateLabel,
                        style: TextStyle(
                          color: const Color(0xFF382321).withValues(alpha: 0.55),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    entry.lookTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF382321),
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      for (var i = 0; i < steps.length && i < 6; i++)
                        Container(
                          width: 14,
                          height: 14,
                          margin: const EdgeInsets.only(right: 5),
                          decoration: BoxDecoration(
                            color: steps[i].shadeColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 1.2,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: onDelete,
                  icon: Icon(
                    LucideIcons.trash2,
                    size: 16,
                    color: const Color(0xFF382321).withValues(alpha: 0.45),
                  ),
                  tooltip: 'Delete saved look',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
                const SizedBox(height: 4),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: Color(0xFFE0537E),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LocalTryOnViewerScreen extends StatefulWidget {
  final SavedGlamEntry entry;
  final VoidCallback onOpenRoutine;
  final VoidCallback onDelete;

  const _LocalTryOnViewerScreen({
    required this.entry,
    required this.onOpenRoutine,
    required this.onDelete,
  });

  @override
  State<_LocalTryOnViewerScreen> createState() =>
      _LocalTryOnViewerScreenState();
}

class _LocalTryOnViewerScreenState extends State<_LocalTryOnViewerScreen> {
  bool _showBare = false;

  @override
  Widget build(BuildContext context) {
    final beforeExists = widget.entry.beforeImagePath.startsWith('data:image/') ||
        (!kIsWeb && File(widget.entry.beforeImagePath).existsSync());
    final imagePath = (_showBare && beforeExists)
        ? widget.entry.beforeImagePath
        : widget.entry.afterImagePath;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EF),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFE7E0),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white),
                      ),
                      child: const Icon(
                        LucideIcons.chevronLeft,
                        size: 20,
                        color: Color(0xFF382321),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.entry.lookTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF382321),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onDelete,
                    icon: const Icon(
                      LucideIcons.trash2,
                      size: 19,
                      color: Color(0xFF382321),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildStoredImage(imagePath, fit: BoxFit.contain),
                      if (beforeExists)
                        Positioned(
                          top: 14,
                          left: 14,
                          child: GestureDetector(
                            onTapDown: (_) => setState(() => _showBare = true),
                            onTapUp: (_) => setState(() => _showBare = false),
                            onTapCancel: () => setState(() => _showBare = false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.58),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _showBare
                                        ? LucideIcons.eyeOff
                                        : LucideIcons.eye,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _showBare ? 'Bare' : 'Hold to Compare',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: GestureDetector(
                onTap: widget.onOpenRoutine,
                child: Container(
                  height: 62,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(31),
                    color: const Color(0xFFF09EB7),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.75),
                      width: 0.8,
                    ),
                    boxShadow: [
                      const BoxShadow(
                        color: Color(0xFFBF617E),
                        offset: Offset(0, 2.4),
                        blurRadius: 0,
                      ),
                      BoxShadow(
                        color: const Color(0xFF4A2535).withValues(alpha: 0.18),
                        offset: const Offset(0, 5.5),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.layers,
                        size: 20,
                        color: Color(0xFF382321),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Open Step-by-Step Routine',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF382321),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
