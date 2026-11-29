import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../models/selfie_calibration.dart';
import '../engine/glam_step_baker.dart';
import '../models/glam_routine_models.dart';
import '../services/glam_routine_generator_service.dart';
import '../services/product_match_service.dart';
import '../widgets/glam_routine_painter.dart';

/// Stories-style interactive Glam Routine screen displaying pre-baked progressive
/// makeup reveals, smooth auto-zoom, and adaptive MediaPipe placement animations.
class GlamRoutineScreen extends StatefulWidget {
  final Uint8List beforeBytes;
  final Uint8List afterBytes;
  final String nbMakeupPrompt;
  final String? lookName;
  final SelfieCalibration? calibration;
  final String? userFeatures;
  final Future<GlamRoutinePlan>? prefetchedPlanFuture;
  final GlamRoutinePlan? initialPlan;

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
  }) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) => GlamRoutineScreen(
          beforeBytes: beforeBytes,
          afterBytes: afterBytes,
          nbMakeupPrompt: nbMakeupPrompt,
          lookName: lookName,
          calibration: calibration,
          userFeatures: userFeatures,
          prefetchedPlanFuture: prefetchedPlanFuture,
          initialPlan: initialPlan,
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

class _GlamRoutineScreenState extends State<GlamRoutineScreen>
    with TickerProviderStateMixin {
  // ReGlam Luxury Palette Tokens
  static const Color _alabasterPearl = Color(0xFFFAF5F2);
  static const Color _silkyChampagne = Color(0xFFF5ECE7);
  static const Color _deepCocoaInk = Color(0xFF2F1D21);
  static const Color _dustyRose = Color(0xFFD86E87);
  static const Color _roseSoft = Color(0xFFF9E4E9);

  late final AnimationController _crossFadeController;
  late final Animation<double> _crossFadeEase;
  late final AnimationController _zoomController;
  late final Animation<double> _zoomEase;
  late final AnimationController _guideAnimController;

  GlamRoutinePlan? _plan;
  BakedRoutineResult? _baked;
  final Map<int, Future<List<StepProductMatch>>> _productCache = {};
  bool _isLoading = true;
  String _loadingLabel = 'Preparing your glam choreography...';

  int _prevStepIndex = 0;
  int _currStepIndex = 0;
  bool _showGuides = true;
  bool _autoZoom = true;

  bool _peekBare = false;
  bool _peekFinal = false;
  DateTime? _peekPressStart;

  double _fromZoom = 1.0;
  double _toZoom = 1.0;
  Offset _fromFocus = const Offset(0.5, 0.5);
  Offset _toFocus = const Offset(0.5, 0.5);

  @override
  void initState() {
    super.initState();

    _crossFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: 1.0,
    );
    _crossFadeEase = CurvedAnimation(
      parent: _crossFadeController,
      curve: Curves.easeInOutCubic,
    );

    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
      value: 1.0,
    );
    _zoomEase = CurvedAnimation(
      parent: _zoomController,
      curve: Curves.easeOutCubic,
    );

    _guideAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();

    _initializeRoutineAndBake();
  }

  Future<void> _initializeRoutineAndBake() async {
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
      _loadingLabel = 'Aligning MediaPipe landmarks & baking steps...';
    });

    final baked = await GlamStepBaker().bake(
      beforeBytes: widget.beforeBytes,
      afterBytes: widget.afterBytes,
      plan: plan,
    );

    if (!mounted) {
      baked.dispose();
      return;
    }

    setState(() {
      _baked = baked;
      _isLoading = false;
      _currStepIndex = 0;
      _prevStepIndex = 0;
    });

    _animateZoomForStep(plan.steps.first, baked.geometry, immediate: true);
  }

  @override
  void dispose() {
    _crossFadeController.dispose();
    _zoomController.dispose();
    _guideAnimController.dispose();
    _baked?.dispose();
    super.dispose();
  }

  void _syncGuideTicker() {
    final shouldPlay = _showGuides && !_peekBare && !_peekFinal;
    if (shouldPlay && !_guideAnimController.isAnimating) {
      _guideAnimController.repeat();
    } else if (!shouldPlay && _guideAnimController.isAnimating) {
      _guideAnimController.stop(canceled: false);
    }
  }

  (double, Offset) _targetZoomForStep(GlamRoutineStep step, FaceGeometry? geo) {
    if (!_autoZoom || geo == null) {
      return (1.0, const Offset(0.5, 0.5));
    }
    return switch (step.zoomTarget) {
      ZoomTarget.full => (1.0, const Offset(0.5, 0.5)),
      ZoomTarget.eye => (1.80, geo.zoomCenterNormalized(ZoomTarget.eye)),
      ZoomTarget.lip => (2.10, geo.zoomCenterNormalized(ZoomTarget.lip)),
    };
  }

  void _animateZoomForStep(
    GlamRoutineStep step,
    FaceGeometry? geo, {
    bool immediate = false,
  }) {
    final (nextZoom, nextFocus) = _targetZoomForStep(step, geo);
    if (immediate) {
      _fromZoom = nextZoom;
      _toZoom = nextZoom;
      _fromFocus = nextFocus;
      _toFocus = nextFocus;
      _zoomController.value = 1.0;
      return;
    }

    final currentZoom =
        ui.lerpDouble(_fromZoom, _toZoom, _zoomEase.value) ?? _toZoom;
    final currentFocus = Offset.lerp(_fromFocus, _toFocus, _zoomEase.value) ??
        _toFocus;

    _fromZoom = currentZoom;
    _fromFocus = currentFocus;
    _toZoom = nextZoom;
    _toFocus = nextFocus;
    _zoomController.forward(from: 0.0);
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

    if (targetIndex == _currStepIndex) return;
    HapticFeedback.selectionClick();

    setState(() {
      _prevStepIndex = _currStepIndex;
      _currStepIndex = targetIndex;
      _peekBare = false;
      _peekFinal = false;
    });

    _syncGuideTicker();
    _crossFadeController.forward(from: 0.0);
    _animateZoomForStep(plan.steps[targetIndex], _baked?.geometry);
  }

  void _toggleGuides() {
    HapticFeedback.lightImpact();
    setState(() => _showGuides = !_showGuides);
    _syncGuideTicker();
  }

  void _toggleAutoZoom() {
    final plan = _plan;
    if (plan == null) return;
    HapticFeedback.lightImpact();
    setState(() => _autoZoom = !_autoZoom);
    _animateZoomForStep(plan.steps[_currStepIndex], _baked?.geometry);
  }

  void _handlePeekDown({required bool isBare}) {
    HapticFeedback.selectionClick();
    _peekPressStart = DateTime.now();
    setState(() {
      if (isBare) {
        _peekBare = true;
        _peekFinal = false;
      } else {
        _peekFinal = true;
        _peekBare = false;
      }
    });
    _syncGuideTicker();
  }

  void _handlePeekUp({required bool isBare, required bool wasActiveBeforeDown}) {
    final start = _peekPressStart;
    final heldMs =
        start == null ? 0 : DateTime.now().difference(start).inMilliseconds;
    // Short tap toggles state on/off; longer press peeks while held and releases.
    if (heldMs < 240 && !wasActiveBeforeDown) {
      return;
    }
    setState(() {
      if (isBare) {
        _peekBare = false;
      } else {
        _peekFinal = false;
      }
    });
    _syncGuideTicker();
  }

  Future<List<StepProductMatch>> _getOrFetchProducts(GlamRoutineStep step) {
    final lookTitle = _plan?.lookTitle ?? widget.lookName ?? 'Custom Glam';
    return _productCache.putIfAbsent(
      step.stepNumber,
      () => ProductMatchService().fetchMatches(
        step: step,
        lookTitle: lookTitle,
        calibration: widget.calibration,
      ),
    );
  }

  void _openTipsSheet(GlamRoutineStep step) {
    HapticFeedback.lightImpact();
    final matchesFuture = _getOrFetchProducts(step);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TipsAndProductSheet(
        step: step,
        matchesFuture: matchesFuture,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    if (_isLoading || _plan == null || _baked == null) {
      return _LoadingShimmerScaffold(
        beforeBytes: widget.beforeBytes,
        statusLabel: _loadingLabel,
        onClose: () => Navigator.of(context).pop(),
      );
    }

    final plan = _plan!;
    final baked = _baked!;
    final steps = plan.steps;
    final currentStep = steps[_currStepIndex];
    final isLastStep = _currStepIndex == steps.length - 1;
    final wasBareActive = _peekBare;
    final wasFinalActive = _peekFinal;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1013),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. 60fps Pre-Baked Progressive Reveal + MediaPipe Guide Canvas
          AnimatedBuilder(
            animation: Listenable.merge([
              _crossFadeController,
              _zoomController,
              _guideAnimController,
            ]),
            builder: (context, _) {
              final zoom =
                  ui.lerpDouble(_fromZoom, _toZoom, _zoomEase.value) ?? 1.0;
              final focus = Offset.lerp(
                    _fromFocus,
                    _toFocus,
                    _zoomEase.value,
                  ) ??
                  const Offset(0.5, 0.5);

              return CustomPaint(
                isComplex: true,
                willChange: true,
                painter: GlamRoutinePainter(
                  baked: baked,
                  currentStep: currentStep,
                  prevStepIndex: _prevStepIndex,
                  currStepIndex: _currStepIndex,
                  totalSteps: steps.length,
                  transitionT: _crossFadeEase.value,
                  animPhase: _guideAnimController.value,
                  zoomFactor: zoom,
                  zoomFocusNorm: focus,
                  showGuides: _showGuides,
                  peekBare: _peekBare,
                  peekFinal: _peekFinal,
                ),
                size: Size.infinite,
              );
            },
          ),

          // Soft editorial top/bottom gradient scrims for crisp readability
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _deepCocoaInk.withValues(alpha: 0.56),
                    Colors.transparent,
                    Colors.transparent,
                    _deepCocoaInk.withValues(alpha: 0.50),
                  ],
                  stops: const [0.0, 0.24, 0.58, 1.0],
                ),
              ),
            ),
          ),

          // 2. Invisible Left/Right Stories Tap Navigation Zones
          Positioned.fill(
            top: topPad + 76,
            bottom: bottomPad + 230,
            child: Row(
              children: [
                Expanded(
                  flex: 32,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _goToStep(_currStepIndex - 1),
                    child: const SizedBox.expand(),
                  ),
                ),
                const Spacer(flex: 36),
                Expanded(
                  flex: 32,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _goToStep(_currStepIndex + 1),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),

          // 3. Top Stories Progress Bar & Controls
          Positioned(
            top: topPad + 10,
            left: 16,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: List.generate(steps.length, (i) {
                    final filled = i <= _currStepIndex;
                    return Expanded(
                      child: Container(
                        height: 3.5,
                        margin: EdgeInsets.only(right: i == steps.length - 1 ? 0 : 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: filled
                              ? _alabasterPearl
                              : _alabasterPearl.withValues(alpha: 0.30),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _GlassTopButton(
                      icon: LucideIcons.x,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.lookTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _alabasterPearl,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const Text(
                            'ReGlam Routine',
                            style: TextStyle(
                              color: _roseSoft,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _TopTogglePill(
                      icon: _showGuides ? LucideIcons.sparkles : LucideIcons.eyeOff,
                      label: _showGuides ? 'Guides On' : 'Guides Off',
                      active: _showGuides,
                      onTap: _toggleGuides,
                    ),
                    const SizedBox(width: 6),
                    _TopTogglePill(
                      icon: _autoZoom ? LucideIcons.scanEye : LucideIcons.maximize2,
                      label: _autoZoom ? 'Zoom: Auto' : 'Zoom: Full',
                      active: _autoZoom,
                      onTap: _toggleAutoZoom,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 4. Floating Right-Side Peek Pills (BARE & 100%)
          Positioned(
            right: 16,
            bottom: bottomPad + 258,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTapDown: (_) => _handlePeekDown(isBare: true),
                  onTapUp: (_) => _handlePeekUp(
                    isBare: true,
                    wasActiveBeforeDown: wasBareActive,
                  ),
                  onTapCancel: () => setState(() {
                    _peekBare = false;
                    _syncGuideTicker();
                  }),
                  child: _FloatingPeekPill(
                    label: 'BARE',
                    icon: LucideIcons.user,
                    active: _peekBare,
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTapDown: (_) => _handlePeekDown(isBare: false),
                  onTapUp: (_) => _handlePeekUp(
                    isBare: false,
                    wasActiveBeforeDown: wasFinalActive,
                  ),
                  onTapCancel: () => setState(() {
                    _peekFinal = false;
                    _syncGuideTicker();
                  }),
                  child: _FloatingPeekPill(
                    label: '100%',
                    icon: LucideIcons.wandSparkles,
                    active: _peekFinal,
                  ),
                ),
              ],
            ),
          ),

          // 5. Bottom Frosted Glass Step Action Card
          Positioned(
            left: 14,
            right: 14,
            bottom: bottomPad + 12,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    color: _alabasterPearl.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.85),
                      width: 1.1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _deepCocoaInk.withValues(alpha: 0.22),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Step Kicker + Shade Swatch Pill
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              currentStep.kicker,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _dustyRose,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _silkyChampagne,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: currentStep.shadeColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: _deepCocoaInk.withValues(alpha: 0.2),
                                        width: 0.7,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      currentStep.shadeName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: _deepCocoaInk,
                                        fontSize: 11,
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
                      const SizedBox(height: 6),

                      // Bold Step Title
                      Text(
                        currentStep.title,
                        style: const TextStyle(
                          color: _deepCocoaInk,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 5),

                      // Crisp Beginner-Friendly Action Sentence
                      Text(
                        currentStep.action,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _deepCocoaInk.withValues(alpha: 0.85),
                          fontSize: 13.0,
                          height: 1.36,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Tool Pill & Tips/Product Match Sheet Trigger
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _silkyChampagne,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    LucideIcons.paintbrush,
                                    size: 13,
                                    color: _deepCocoaInk,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      currentStep.tool,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: _deepCocoaInk,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => _openTipsSheet(currentStep),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _roseSoft,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _dustyRose.withValues(alpha: 0.25),
                                ),
                              ),
                              child: const Text(
                                'Tips & Product Match ↑',
                                style: TextStyle(
                                  color: _dustyRose,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Prev / Next Controls
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _currStepIndex > 0
                                  ? () => _goToStep(_currStepIndex - 1)
                                  : null,
                              icon: const Icon(LucideIcons.chevronLeft, size: 17),
                              label: const Text('Prev'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _deepCocoaInk,
                                disabledForegroundColor:
                                    _deepCocoaInk.withValues(alpha: 0.30),
                                side: BorderSide(
                                  color: _deepCocoaInk.withValues(
                                    alpha: _currStepIndex > 0 ? 0.18 : 0.08,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              onPressed: () => _goToStep(_currStepIndex + 1),
                              icon: Icon(
                                isLastStep
                                    ? LucideIcons.check
                                    : LucideIcons.chevronRight,
                                size: 17,
                              ),
                              label: Text(
                                isLastStep ? 'Done • Look Complete' : 'Next Step',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _dustyRose,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingShimmerScaffold extends StatefulWidget {
  final Uint8List beforeBytes;
  final String statusLabel;
  final VoidCallback onClose;

  const _LoadingShimmerScaffold({
    required this.beforeBytes,
    required this.statusLabel,
    required this.onClose,
  });

  @override
  State<_LoadingShimmerScaffold> createState() => _LoadingShimmerScaffoldState();
}

class _LoadingShimmerScaffoldState extends State<_LoadingShimmerScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF5F2),
      body: Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Image.memory(widget.beforeBytes, fit: BoxFit.cover),
          ),
          Container(color: const Color(0xFFFAF5F2).withValues(alpha: 0.72)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _GlassTopButton(icon: LucideIcons.x, onTap: widget.onClose),
                  const Spacer(),
                  Center(
                    child: AnimatedBuilder(
                      animation: _shimmerController,
                      builder: (context, child) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: LinearGradient(
                              begin: Alignment(-1.0 + 2.0 * _shimmerController.value, -0.3),
                              end: Alignment(1.0 + 2.0 * _shimmerController.value, 0.3),
                              colors: const [
                                Color(0xFFF5ECE7),
                                Color(0xFFF9E4E9),
                                Color(0xFFF5ECE7),
                              ],
                            ),
                            border: Border.all(color: Colors.white, width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2F1D21).withValues(alpha: 0.12),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Color(0xFFD86E87),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  widget.statusLabel,
                                  style: const TextStyle(
                                    color: Color(0xFF2F1D21),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassTopButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _GlassTopButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFF2F1D21).withValues(alpha: 0.48),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
        ),
        child: Icon(icon, size: 17, color: const Color(0xFFFAF5F2)),
      ),
    );
  }
}

class _TopTogglePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TopTogglePill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFFD86E87).withValues(alpha: 0.90)
              : const Color(0xFF2F1D21).withValues(alpha: 0.50),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12.5, color: const Color(0xFFFAF5F2)),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFFAF5F2),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingPeekPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;

  const _FloatingPeekPill({
    required this.label,
    required this.icon,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFFD86E87)
            : const Color(0xFF2F1D21).withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: active ? 0.85 : 0.32),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFFFAF5F2)),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFFAF5F2),
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _TipsAndProductSheet extends StatelessWidget {
  final GlamRoutineStep step;
  final Future<List<StepProductMatch>> matchesFuture;

  const _TipsAndProductSheet({
    required this.step,
    required this.matchesFuture,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.84;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Container(
        padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad + 20),
        decoration: const BoxDecoration(
          color: Color(0xFFFAF5F2),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2F1D21).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                step.title,
                style: const TextStyle(
                  color: Color(0xFF2F1D21),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 14),
              _SheetTipRow(
                icon: LucideIcons.circleAlert,
                badge: 'Common Mistake',
                accent: const Color(0xFFB84D65),
                text: step.mistake,
              ),
              const SizedBox(height: 10),
              _SheetTipRow(
                icon: LucideIcons.wrench,
                badge: 'Easy Fix',
                accent: const Color(0xFF2F1D21),
                text: step.fix,
              ),
              const SizedBox(height: 10),
              _SheetTipRow(
                icon: LucideIcons.hand,
                badge: 'Beginner No-Brush Hack',
                accent: const Color(0xFFD86E87),
                text: step.hack,
              ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Text(
                        'TIER-1 PICKS FOR YOUR SKIN',
                        style: TextStyle(
                          color: Color(0xFFD86E87),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Google Verified • Swipe →',
                        style: TextStyle(
                          color: const Color(0xFF2F1D21).withValues(alpha: 0.50),
                          fontSize: 10.5,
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
                      itemBuilder: (_, idx) =>
                          _ProductMatchCard(match: items[idx]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductCardSkeleton extends StatelessWidget {
  const _ProductCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 236,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5ECE7),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 70,
            decoration: BoxDecoration(
              color: const Color(0xFFF9E4E9).withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFD86E87),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 110,
            height: 10,
            decoration: BoxDecoration(
              color: const Color(0xFF2F1D21).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 170,
            height: 14,
            decoration: BoxDecoration(
              color: const Color(0xFF2F1D21).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 140,
            height: 10,
            decoration: BoxDecoration(
              color: const Color(0xFF2F1D21).withValues(alpha: 0.08),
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
      width: 244,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5ECE7),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2F1D21).withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                            color: const Color(0xFFF9E4E9),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            match.tier,
                            style: const TextStyle(
                              color: Color(0xFFD86E87),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          match.priceEstimate,
                          style: const TextStyle(
                            color: Color(0xFF2F1D21),
                            fontSize: 12,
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
                      style: TextStyle(
                        color: const Color(0xFF2F1D21).withValues(alpha: 0.60),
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
                        color: Color(0xFF2F1D21),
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
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFAF5F2), Color(0xFFF9E4E9)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white),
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

class _SheetTipRow extends StatelessWidget {
  final IconData icon;
  final String badge;
  final Color accent;
  final String text;

  const _SheetTipRow({
    required this.icon,
    required this.badge,
    required this.accent,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9E4E9).withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: accent),
          const SizedBox(width: 10),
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
                    color: Color(0xFF2F1D21),
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
