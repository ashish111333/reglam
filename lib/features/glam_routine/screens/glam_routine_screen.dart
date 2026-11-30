import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../models/selfie_calibration.dart';
import '../../../services/hybrid_ai_service.dart';
import '../../../services/local_glam_store.dart';
import '../models/glam_routine_models.dart';
import '../services/glam_routine_generator_service.dart';
import '../services/product_match_service.dart';

/// Clean, beginner-friendly text-card Glam Routine screen with Try-On
/// reference preview and Tier-1 Google-grounded product recommendations.
class GlamRoutineScreen extends StatefulWidget {
  final Uint8List beforeBytes;
  final Uint8List afterBytes;
  final String nbMakeupPrompt;
  final String? lookName;
  final SelfieCalibration? calibration;
  final String? userFeatures;
  final Future<GlamRoutinePlan>? prefetchedPlanFuture;
  final GlamRoutinePlan? initialPlan;
  final String? savedEntryId;
  final Map<int, List<StepProductMatch>>? initialProductsByStep;

  const GlamRoutineScreen({
    super.key,
    required this.beforeBytes,
    required this.afterBytes,
    required this.nbMakeupPrompt,
    this.lookName,
    this.calibration,
    this.userFeatures,
    this.prefetchedPlanFuture,
    this.initialPlan,
    this.savedEntryId,
    this.initialProductsByStep,
  });

  static Future<void> open(
    BuildContext context, {
    required Uint8List beforeBytes,
    required Uint8List afterBytes,
    required String nbMakeupPrompt,
    String? lookName,
    SelfieCalibration? calibration,
    String? userFeatures,
    Future<GlamRoutinePlan>? prefetchedPlanFuture,
    GlamRoutinePlan? initialPlan,
    String? savedEntryId,
    Map<int, List<StepProductMatch>>? initialProductsByStep,
  }) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) => GlamRoutineScreen(
          beforeBytes: beforeBytes,
          afterBytes: afterBytes,
          nbMakeupPrompt: nbMakeupPrompt,
          lookName: lookName,
          calibration: calibration,
          userFeatures: userFeatures,
          prefetchedPlanFuture: prefetchedPlanFuture,
          initialPlan: initialPlan,
          savedEntryId: savedEntryId,
          initialProductsByStep: initialProductsByStep,
        ),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    );
  }

  @override
  State<GlamRoutineScreen> createState() => _GlamRoutineScreenState();
}

class _GlamRoutineScreenState extends State<GlamRoutineScreen> {
  // HomeScreen / ScanLookScreen luxury aesthetic tokens
  static const Color _canvas = Color(0xFFF6F3EF);
  static const Color _creamTop = Color(0xFFF6EFE8);
  static const Color _creamBottom = Color(0xFFF0E6DE);
  static const Color _espresso = Color(0xFF382321);
  static const Color _accentPink = Color(0xFFE0537E);
  static const Color _blushPill = Color(0xFFFDECEF);
  static const Color _backPillBg = Color(0xFFEFE7E0);

  late final PageController _pageController;
  final Map<int, Future<List<StepProductMatch>>> _productCache = {};

  GlamRoutinePlan? _plan;
  bool _isLoading = true;
  int _currStepIndex = 0;
  bool _showBareSelfie = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    final preloaded = widget.initialProductsByStep;
    if (preloaded != null) {
      for (final entry in preloaded.entries) {
        if (entry.value.isNotEmpty) {
          _productCache[entry.key] = Future.value(entry.value);
        }
      }
    }
    _loadPlan();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadPlan() async {
    GlamRoutinePlan plan;
    if (widget.initialPlan != null) {
      plan = widget.initialPlan!;
    } else if (widget.prefetchedPlanFuture != null) {
      plan = await widget.prefetchedPlanFuture!.catchError(
        (_) => GlamRoutinePlan.fallback(
          lookTitle: widget.lookName,
          nbMakeupPrompt: widget.nbMakeupPrompt,
        ),
      );
    } else {
      plan = await GlamRoutineGeneratorService().generateRoutine(
        nbMakeupPrompt: widget.nbMakeupPrompt,
        lookName: widget.lookName,
        calibration: widget.calibration,
        userFeatures: widget.userFeatures,
      );
    }

    if (!mounted) return;
    setState(() {
      _plan = plan;
      _isLoading = false;
      _currStepIndex = 0;
    });
    if (plan.steps.isNotEmpty) {
      _getOrFetchProducts(plan.steps.first, plan.lookTitle);
    }
  }

  Future<void> _openCoachSheet(
    GlamRoutineStep step,
    String lookTitle,
  ) async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _HybridCoachSheet(
        step: step,
        lookTitle: lookTitle,
        calibration: widget.calibration,
      ),
    );
  }

  Future<List<StepProductMatch>> _getOrFetchProducts(
    GlamRoutineStep step,
    String lookTitle,
  ) {
    return _productCache.putIfAbsent(
      step.stepNumber,
      () async {
        final matches = await ProductMatchService().fetchMatches(
          step: step,
          lookTitle: lookTitle,
          calibration: widget.calibration,
        );
        final entryId = widget.savedEntryId;
        if (entryId != null && entryId.isNotEmpty && matches.isNotEmpty) {
          unawaited(
            LocalGlamStore.instance
                .saveStepProducts(
                  entryId: entryId,
                  stepNumber: step.stepNumber,
                  matches: matches,
                )
                .catchError((_) {}),
          );
        }
        return matches;
      },
    );
  }

  void _goToStep(int targetIndex) {
    final plan = _plan;
    if (plan == null || plan.steps.isEmpty) return;
    if (targetIndex < 0) return;

    if (targetIndex >= plan.steps.length) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop();
      return;
    }

    HapticFeedback.selectionClick();
    _pageController.animateToPage(
      targetIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _plan == null) {
      return Scaffold(
        backgroundColor: _canvas,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: _accentPink),
                const SizedBox(height: 16),
                Text(
                  'Writing your step-by-step routine...',
                  style: TextStyle(
                    color: _espresso.withValues(alpha: 0.85),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final plan = _plan!;
    final steps = plan.steps;
    final isLastStep = _currStepIndex == steps.length - 1;

    return Scaffold(
      backgroundColor: _canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Top Header + Progress
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).pop();
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: _backPillBg,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0D382321),
                                blurRadius: 5,
                                offset: Offset(0, 1.5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            LucideIcons.chevronLeft,
                            size: 20,
                            color: _espresso,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plan.lookTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _espresso,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              'Step ${_currStepIndex + 1} of ${steps.length} • Beginner Guide',
                              style: const TextStyle(
                                color: _accentPink,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (plan.inferenceSource != null) ...[
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: plan.inferenceSource!
                                          .startsWith('On-Device')
                                      ? const Color(0xFFE7F6EC)
                                      : const Color(0xFFF3EAE4),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: plan.inferenceSource!
                                            .startsWith('On-Device')
                                        ? const Color(0xFF4CAF50)
                                            .withValues(alpha: 0.45)
                                        : const Color(0xFFD8CABF),
                                  ),
                                ),
                                child: Text(
                                  plan.inferenceSource!.startsWith('On-Device')
                                      ? '⚡ ${plan.inferenceSource}'
                                      : '☁️ ${plan.inferenceSource}',
                                  style: TextStyle(
                                    color: plan.inferenceSource!
                                            .startsWith('On-Device')
                                        ? const Color(0xFF1F6E38)
                                        : _espresso.withValues(alpha: 0.78),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Ask Hybrid Beauty Coach (works offline via Gemini Nano!)
                      GestureDetector(
                        onTap: () => _openCoachSheet(
                          steps[_currStepIndex],
                          plan.lookTitle,
                        ),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEDF2),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _accentPink.withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.sparkles,
                                size: 13,
                                color: _accentPink,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Coach',
                                style: TextStyle(
                                  color: _espresso,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Toggle Try-On vs Bare reference preview
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _showBareSelfie = !_showBareSelfie);
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _showBareSelfie ? _espresso : _blushPill,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _showBareSelfie
                                    ? LucideIcons.user
                                    : LucideIcons.sparkles,
                                size: 13,
                                color: _showBareSelfie ? _canvas : _accentPink,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _showBareSelfie ? 'Bare Selfie' : 'Try-On Look',
                                style: TextStyle(
                                  color: _showBareSelfie ? _canvas : _accentPink,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(steps.length, (i) {
                      final active = i <= _currStepIndex;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => _goToStep(i),
                          child: Container(
                            height: 4.5,
                            margin: EdgeInsets.only(
                              right: i == steps.length - 1 ? 0 : 6,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: active
                                  ? _accentPink
                                  : _espresso.withValues(alpha: 0.12),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            // Compact Reference Photo Strip (Try-On vs Bare)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Container(
                height: 152,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_creamTop, _creamBottom],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white, width: 1.0),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x134A2535),
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(23),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(
                        _showBareSelfie ? widget.beforeBytes : widget.afterBytes,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -0.25),
                      ),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _espresso.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            _showBareSelfie
                                ? 'Your Bare Selfie (tap top-right to switch)'
                                : 'Your Goal Look (tap top-right to compare)',
                            style: const TextStyle(
                              color: _canvas,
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
            ),

            // Swipeable Step Cards
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                itemCount: steps.length,
                onPageChanged: (idx) {
                  setState(() => _currStepIndex = idx);
                  _getOrFetchProducts(steps[idx], plan.lookTitle);
                },
                itemBuilder: (context, idx) {
                  final step = steps[idx];
                  final matchesFuture =
                      _getOrFetchProducts(step, plan.lookTitle);
                  return _StepDetailPage(
                    step: step,
                    matchesFuture: matchesFuture,
                  );
                },
              ),
            ),

            // Bottom Tactile Claymorphic Prev / Next Controls (matching ScanLookScreen)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: _canvas,
                border: Border(
                  top: BorderSide(
                    color: _espresso.withValues(alpha: 0.06),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TactileCreamButton(
                      label: 'Prev',
                      icon: LucideIcons.chevronLeft,
                      enabled: _currStepIndex > 0,
                      onTap: _currStepIndex > 0
                          ? () => _goToStep(_currStepIndex - 1)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: _TactileScanStyleNextButton(
                      label: isLastStep ? 'Done • Look Complete' : 'Next Step',
                      icon: isLastStep
                          ? LucideIcons.check
                          : LucideIcons.chevronRight,
                      onTap: () => _goToStep(_currStepIndex + 1),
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
}

class _StepDetailPage extends StatelessWidget {
  final GlamRoutineStep step;
  final Future<List<StepProductMatch>> matchesFuture;

  const _StepDetailPage({
    required this.step,
    required this.matchesFuture,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Main Easy-to-Follow Step Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF6EFE8), Color(0xFFF0E6DE)],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white, width: 1.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x134A2535),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        step.kicker,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFE0537E),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF5F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: step.shadeColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF2F1D21)
                                      .withValues(alpha: 0.2),
                                  width: 0.7,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                step.shadeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF2F1D21),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  step.title,
                  style: const TextStyle(
                    color: Color(0xFF2F1D21),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 12),

                // Where to Apply Pill
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF5F2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        LucideIcons.mapPin,
                        size: 16,
                        color: Color(0xFFD86E87),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'WHERE TO APPLY',
                              style: TextStyle(
                                color: Color(0xFFD86E87),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              step.whereToApply,
                              style: const TextStyle(
                                color: Color(0xFF2F1D21),
                                fontSize: 13.5,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // How to Do It (Clear Beginner Sentences)
                Text(
                  step.action,
                  style: TextStyle(
                    color: const Color(0xFF2F1D21).withValues(alpha: 0.90),
                    fontSize: 15,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),

                // Tool Pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF8F5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF382321).withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.paintbrush,
                        size: 14,
                        color: Color(0xFFE0537E),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Use: ${step.tool}',
                          style: const TextStyle(
                            color: Color(0xFF382321),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Unified Warm Cream Beginner Tips Card (no washed-out pink blocks)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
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
                  offset: Offset(0, 1.8),
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: Color(0x134A2535),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                _TipBannerRow(
                  icon: LucideIcons.circleAlert,
                  badge: 'Avoid This Mistake',
                  accent: const Color(0xFFE0537E),
                  text: step.mistake,
                ),
                Divider(
                  height: 20,
                  thickness: 0.8,
                  color: const Color(0xFF382321).withValues(alpha: 0.08),
                ),
                _TipBannerRow(
                  icon: LucideIcons.wrench,
                  badge: 'Quick Fix',
                  accent: const Color(0xFF382321),
                  text: step.fix,
                ),
                Divider(
                  height: 20,
                  thickness: 0.8,
                  color: const Color(0xFF382321).withValues(alpha: 0.08),
                ),
                _TipBannerRow(
                  icon: LucideIcons.hand,
                  badge: 'Easy No-Brush Hack',
                  accent: const Color(0xFFE0537E),
                  text: step.hack,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Tier-1 Google-Grounded Product Suggestions Carousel
          Row(
            children: [
              const Text(
                'TIER-1 PICKS FOR YOUR SKIN',
                style: TextStyle(
                  color: Color(0xFF382321),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              Text(
                'Google Verified • Swipe →',
                style: TextStyle(
                  color: const Color(0xFF382321).withValues(alpha: 0.58),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 214,
            child: FutureBuilder<List<StepProductMatch>>(
              future: matchesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: 3,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, _) => const _ProductCardSkeleton(),
                  );
                }
                final items = snapshot.data ??
                    ProductMatchService.fallbackForStep(step: step);
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _ProductMatchCard(match: items[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TipBannerRow extends StatelessWidget {
  final IconData icon;
  final String badge;
  final Color accent;
  final String text;

  const _TipBannerRow({
    required this.icon,
    required this.badge,
    required this.accent,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xFFFAF8F5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0xFF382321).withValues(alpha: 0.08),
            ),
          ),
          child: Icon(icon, size: 15, color: accent),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                badge,
                style: TextStyle(
                  color: accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: const TextStyle(
                  color: Color(0xFF382321),
                  fontSize: 13,
                  height: 1.38,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProductCardSkeleton extends StatelessWidget {
  const _ProductCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 244,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6EFE8), Color(0xFFF0E6DE)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFE0537E),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 110,
            height: 10,
            decoration: BoxDecoration(
              color: const Color(0xFF382321).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 170,
            height: 14,
            decoration: BoxDecoration(
              color: const Color(0xFF382321).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductMatchCard extends StatelessWidget {
  final StepProductMatch match;

  const _ProductMatchCard({required this.match});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 248,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6EFE8), Color(0xFFF0E6DE)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFD8CABF),
            offset: Offset(0, 1.8),
            blurRadius: 0,
          ),
          BoxShadow(
            color: Color(0x134A2535),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CosmeticProductVisual(
                packaging: match.packaging,
                shadeColor: match.shadeColor,
              ),
              const SizedBox(width: 12),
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
                            match.tier,
                            style: const TextStyle(
                              color: Color(0xFFE0537E),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          match.priceEstimate,
                          style: const TextStyle(
                            color: Color(0xFF382321),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${match.brand.toUpperCase()} • ${match.retailerHint.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF5E4844),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                    Text(
                      match.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF382321),
                        fontSize: 13.5,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF5F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: match.shadeColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF2F1D21).withValues(alpha: 0.2),
                      width: 0.7,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${match.shadeRecommendation} • ${match.finish}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF2F1D21),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              match.whyItFitsHer,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: const Color(0xFF2F1D21).withValues(alpha: 0.80),
                fontSize: 11.5,
                height: 1.32,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CosmeticProductVisual extends StatelessWidget {
  final ProductPackagingType packaging;
  final Color shadeColor;

  const _CosmeticProductVisual({
    required this.packaging,
    required this.shadeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 70,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF382321).withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF382321).withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _CosmeticPackagingPainter(
          packaging: packaging,
          shadeColor: shadeColor,
        ),
      ),
    );
  }
}

class _CosmeticPackagingPainter extends CustomPainter {
  final ProductPackagingType packaging;
  final Color shadeColor;

  const _CosmeticPackagingPainter({
    required this.packaging,
    required this.shadeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final roseGold = Paint()..color = const Color(0xFFD6A89E);
    final darkInk = Paint()..color = const Color(0xFF2F1D21);
    final shadePaint = Paint()..color = shadeColor;
    final glassHighlight = Paint()..color = Colors.white.withValues(alpha: 0.48);

    switch (packaging) {
      case ProductPackagingType.compact:
        canvas.drawCircle(Offset(w * 0.5, h * 0.52), w * 0.34, roseGold);
        canvas.drawCircle(Offset(w * 0.5, h * 0.52), w * 0.25, shadePaint);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.5, h * 0.52), radius: w * 0.22),
          -2.4,
          1.2,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round
            ..color = Colors.white.withValues(alpha: 0.55),
        );
      case ProductPackagingType.palette:
        final box = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.5, h * 0.52), width: w * 0.66, height: h * 0.54),
          const Radius.circular(7),
        );
        canvas.drawRRect(box, darkInk);
        final panW = w * 0.22;
        final panH = h * 0.17;
        final pans = [
          Offset(w * 0.36, h * 0.41),
          Offset(w * 0.64, h * 0.41),
          Offset(w * 0.36, h * 0.63),
          Offset(w * 0.64, h * 0.63),
        ];
        final shades = [
          Color.lerp(shadeColor, Colors.white, 0.35)!,
          shadeColor,
          Color.lerp(shadeColor, const Color(0xFF2F1D21), 0.25)!,
          Color.lerp(shadeColor, const Color(0xFFF5ECE7), 0.45)!,
        ];
        for (var i = 0; i < 4; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: pans[i], width: panW, height: panH),
              const Radius.circular(3),
            ),
            Paint()..color = shades[i],
          );
        }
      case ProductPackagingType.pencil:
        canvas.save();
        canvas.translate(w * 0.5, h * 0.5);
        canvas.rotate(-0.55);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 8, height: h * 0.68),
            const Radius.circular(3),
          ),
          darkInk,
        );
        canvas.drawRect(Rect.fromLTWH(-4, -h * 0.34, 8, 9), shadePaint);
        canvas.restore();
      case ProductPackagingType.lipstick:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.5, h * 0.68), width: 20, height: h * 0.36),
            const Radius.circular(4),
          ),
          roseGold,
        );
        final bullet = Path()
          ..moveTo(w * 0.5 - 7, h * 0.50)
          ..lineTo(w * 0.5 - 7, h * 0.26)
          ..lineTo(w * 0.5 + 7, h * 0.19)
          ..lineTo(w * 0.5 + 7, h * 0.50)
          ..close();
        canvas.drawPath(bullet, shadePaint);
      case ProductPackagingType.wand:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.5, h * 0.27), width: 16, height: h * 0.24),
            const Radius.circular(4),
          ),
          roseGold,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.5, h * 0.60), width: 20, height: h * 0.44),
            const Radius.circular(6),
          ),
          shadePaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.5 - 6, h * 0.44, 3, h * 0.28),
            const Radius.circular(2),
          ),
          glassHighlight,
        );
      case ProductPackagingType.pot:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.5, h * 0.60), width: w * 0.62, height: h * 0.32),
            const Radius.circular(8),
          ),
          shadePaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.5, h * 0.40), width: w * 0.64, height: h * 0.14),
            const Radius.circular(5),
          ),
          roseGold,
        );
      case ProductPackagingType.bottle:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.5, h * 0.26), width: 14, height: h * 0.20),
            const Radius.circular(3),
          ),
          darkInk,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.5, h * 0.58), width: 24, height: h * 0.48),
            const Radius.circular(7),
          ),
          shadePaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.5 - 7, h * 0.40, 3.5, h * 0.32),
            const Radius.circular(2),
          ),
          glassHighlight,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _CosmeticPackagingPainter oldDelegate) =>
      oldDelegate.packaging != packaging || oldDelegate.shadeColor != shadeColor;
}

/// Secondary claymorphic cream pill matching `ScanLookScreen` secondary buttons.
class _TactileCreamButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;

  const _TactileCreamButton({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_TactileCreamButton> createState() => _TactileCreamButtonState();
}

class _TactileCreamButtonState extends State<_TactileCreamButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final pressed = _isPressed && widget.enabled;
    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: widget.enabled
          ? (_) {
              setState(() => _isPressed = false);
              HapticFeedback.lightImpact();
              widget.onTap?.call();
            }
          : null,
      onTapCancel: () => setState(() => _isPressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: widget.enabled ? 1.0 : 0.45,
        child: AnimatedScale(
          scale: pressed ? 0.965 : 1.0,
          duration: Duration(milliseconds: pressed ? 90 : 180),
          child: Container(
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(27),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF6EFE8), Color(0xFFF0E6DE)],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.85),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD8CABF),
                  offset: Offset(0, pressed ? 0.8 : 2.2),
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: const Color(0xFF4A2535).withValues(alpha: 0.10),
                  offset: Offset(0, pressed ? 2.0 : 4.5),
                  blurRadius: pressed ? 4.0 : 9.0,
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, size: 17, color: const Color(0xFF382321)),
                const SizedBox(width: 4),
                Text(
                  widget.label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF382321),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Primary Milky Rose `#F09EB7` claymorphic CTA matching `ScanLookScreen`'s Scan button.
class _TactileScanStyleNextButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _TactileScanStyleNextButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_TactileScanStyleNextButton> createState() =>
      _TactileScanStyleNextButtonState();
}

class _TactileScanStyleNextButtonState
    extends State<_TactileScanStyleNextButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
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
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(27),
            color: const Color(0xFFF09EB7),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.75),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFBF617E),
                offset: Offset(0, _isPressed ? 0.9 : 2.4),
                blurRadius: 0,
              ),
              BoxShadow(
                color: const Color(0xFF4A2535)
                    .withValues(alpha: _isPressed ? 0.10 : 0.18),
                offset: Offset(0, _isPressed ? 2.0 : 5.5),
                blurRadius: _isPressed ? 4.0 : 10.0,
              ),
              BoxShadow(
                color: const Color(0xFF4A2535)
                    .withValues(alpha: _isPressed ? 0.05 : 0.10),
                offset: Offset(0, _isPressed ? 3.5 : 10.0),
                blurRadius: _isPressed ? 7.0 : 16.0,
                spreadRadius: -2,
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.85),
                offset: const Offset(0, -1.0),
                blurRadius: 1.5,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF382321),
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(widget.icon, size: 18, color: const Color(0xFF382321)),
            ],
          ),
        ),
      ),
    );
  }
}


class _HybridCoachSheet extends StatefulWidget {
  const _HybridCoachSheet({
    required this.step,
    required this.lookTitle,
    this.calibration,
  });

  final GlamRoutineStep step;
  final String lookTitle;
  final SelfieCalibration? calibration;

  @override
  State<_HybridCoachSheet> createState() => _HybridCoachSheetState();
}

class _HybridCoachSheetState extends State<_HybridCoachSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _loading = false;
  HybridAiResult? _result;
  String? _error;

  static const List<String> _quickPrompts = [
    'Can I use my fingers instead of a brush?',
    'How do I adapt this for oily skin?',
    'What if I accidentally apply too much?',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _ask(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final cal = widget.calibration;
      final featureNote = cal == null
          ? ''
          : 'User features: ${cal.skinDepth} skin, ${cal.undertone} undertone, ${cal.skinType} skin type, ${cal.eyeShape} eyes.';
      final res = await HybridAiService.generateText(
        systemPrompt:
            'You are ReGlam Coach, a warm beginner makeup assistant. Answer in 2-3 short plain-text sentences without markdown or bullet lists.',
        userPrompt:
            'Look: ${widget.lookTitle}\nStep: ${widget.step.title} (${widget.step.whereToApply})\nAction: ${widget.step.action}\n$featureNote\nQuestion: $trimmed',
      );
      if (!mounted) return;
      setState(() {
        _result = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.78;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF6EFE8),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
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
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    LucideIcons.sparkles,
                    size: 18,
                    color: Color(0xFFE0537E),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ask Coach · ${widget.step.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF382321),
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickPrompts.map((q) {
                  return GestureDetector(
                    onTap: () {
                      _controller.text = q;
                      _ask(q);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFD8CABF)),
                      ),
                      child: Text(
                        q,
                        style: const TextStyle(
                          color: Color(0xFF382321),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onSubmitted: _ask,
                      style: const TextStyle(
                        color: Color(0xFF382321),
                        fontSize: 13.5,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Ask anything about this step...',
                        hintStyle: const TextStyle(
                          color: Color(0xFF8B736E),
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: Color(0xFFD8CABF)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: Color(0xFFD8CABF)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _loading ? null : () => _ask(_controller.text),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF09EB7),
                      foregroundColor: const Color(0xFF382321),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF382321),
                            ),
                          )
                        : const Text(
                            'Ask',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                  ),
                ],
              ),
              if (_result != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFD8CABF)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _result!.source ==
                                  HybridInferenceSource.onDevice
                              ? const Color(0xFFE7F6EC)
                              : const Color(0xFFF3EAE4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _result!.source == HybridInferenceSource.onDevice
                              ? '⚡ ${_result!.badgeLabel}'
                              : '☁️ ${_result!.badgeLabel}',
                          style: TextStyle(
                            color: _result!.source ==
                                    HybridInferenceSource.onDevice
                                ? const Color(0xFF1F6E38)
                                : const Color(0xFF382321),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _result!.text
                            .replaceAll('**', '')
                            .replaceAll('* ', '• ')
                            .trim(),
                        style: const TextStyle(
                          color: Color(0xFF382321),
                          fontSize: 13.5,
                          height: 1.42,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Color(0xFFC62828),
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    ),
    );
  }
}
