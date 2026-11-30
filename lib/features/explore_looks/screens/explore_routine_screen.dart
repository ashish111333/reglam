import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/explore_step_baker.dart';
import '../models/explore_look_models.dart';
import '../widgets/explore_routine_painter.dart';

/// Stories-style interactive step-by-step Explore Look routine player.
///
/// Bakes progressive MediaPipe masks from [beforeBytes] and [afterBytes] via
/// [ExploreStepBaker] and animates each movement-focused step in [spec] with
/// auto-zoom, animated placement guides, and bare/final peek controls.
class ExploreRoutineScreen extends StatefulWidget {
  const ExploreRoutineScreen({
    super.key,
    required this.beforeBytes,
    required this.afterBytes,
    required this.spec,
  });

  /// Original bare selfie image bytes.
  final Uint8List beforeBytes;

  /// Generated try-on final image bytes.
  final Uint8List afterBytes;

  /// Deterministic look specification containing steps and animations.
  final ExploreLookSpec spec;

  /// Pushes [ExploreRoutineScreen] onto the root navigator.
  static Future<void> open(
    BuildContext context, {
    required Uint8List beforeBytes,
    required Uint8List afterBytes,
    required ExploreLookSpec spec,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ExploreRoutineScreen(
          beforeBytes: beforeBytes,
          afterBytes: afterBytes,
          spec: spec,
        ),
      ),
    );
  }

  @override
  State<ExploreRoutineScreen> createState() => _ExploreRoutineScreenState();
}

class _ExploreRoutineScreenState extends State<ExploreRoutineScreen>
    with TickerProviderStateMixin {
  static const Color _bgCanvas = Color(0xFFF6F3EF);
  static const Color _inkEspresso = Color(0xFF382321);
  static const Color _inkMuted = Color(0xFF705853);
  static const Color _cardCreamTop = Color(0xFFF6EFE8);
  static const Color _cardCreamBottom = Color(0xFFF0E6DE);
  static const Color _biscuitShelf = Color(0xFFD8CABF);
  static const Color _milkyRose = Color(0xFFF09EB7);
  static const Color _milkyRoseShelf = Color(0xFFBF617E);
  static const Color _accentRose = Color(0xFFE0537E);

  late final AnimationController _crossFadeController;
  late final AnimationController _zoomController;
  late final AnimationController _guideAnimController;

  ExploreBakedResult? _baked;
  String? _bakeError;
  bool _isBaking = true;

  int _currStepIndex = 0;
  int _prevStepIndex = 0;
  bool _showGuides = true;
  bool _autoZoomEnabled = true;
  bool _peekBare = false;
  bool _peekFinal = false;

  double _startZoom = 1.0;
  double _targetZoom = 1.0;
  Offset _startFocus = const Offset(0.5, 0.5);
  Offset _targetFocus = const Offset(0.5, 0.5);

  @override
  void initState() {
    super.initState();

    _crossFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      value: 1.0,
    );

    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: 1.0,
    );

    _guideAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _bakeRoutine();
  }

  @override
  void dispose() {
    _crossFadeController.dispose();
    _zoomController.dispose();
    _guideAnimController.dispose();
    _baked?.dispose();
    super.dispose();
  }

  Future<void> _bakeRoutine() async {
    try {
      final result = await ExploreStepBaker().bake(
        beforeBytes: widget.beforeBytes,
        afterBytes: widget.afterBytes,
        spec: widget.spec,
      );
      if (!mounted) {
        result.dispose();
        return;
      }

      setState(() {
        _baked = result;
        _isBaking = false;
        _bakeError = null;
      });
      _animateZoomForStep(0, immediate: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBaking = false;
        _bakeError = e.toString();
      });
    }
  }

  double _zoomForTarget(ExploreZoomTarget target) {
    if (!_autoZoomEnabled) return 1.0;
    switch (target) {
      case ExploreZoomTarget.full:
        return 1.0;
      case ExploreZoomTarget.eye:
        return 1.80;
      case ExploreZoomTarget.lip:
        return 2.10;
    }
  }

  double get _currentZoom {
    final t = Curves.easeInOutCubic.transform(_zoomController.value);
    return lerpDouble(_startZoom, _targetZoom, t) ?? _targetZoom;
  }

  Offset get _currentFocus {
    final t = Curves.easeInOutCubic.transform(_zoomController.value);
    return Offset.lerp(_startFocus, _targetFocus, t) ?? _targetFocus;
  }

  void _animateZoomForStep(int stepIndex, {bool immediate = false}) {
    final baked = _baked;
    if (baked == null || widget.spec.steps.isEmpty) return;

    final step = widget.spec.steps[stepIndex];
    final nextZoom = _zoomForTarget(step.zoomTarget);
    final nextFocus = _autoZoomEnabled
        ? (baked.geometry?.zoomCenterNormalized(step.zoomTarget) ??
            const Offset(0.5, 0.5))
        : const Offset(0.5, 0.5);

    _startZoom = _currentZoom;
    _startFocus = _currentFocus;
    _targetZoom = nextZoom;
    _targetFocus = nextFocus;

    if (immediate) {
      _zoomController.value = 1.0;
    } else {
      _zoomController.forward(from: 0.0);
    }
  }

  void _goToStep(int nextIndex) {
    final total = widget.spec.steps.length;
    if (nextIndex < 0 || nextIndex >= total || nextIndex == _currStepIndex) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _prevStepIndex = _currStepIndex;
      _currStepIndex = nextIndex;
    });
    _crossFadeController.forward(from: 0.0);
    _animateZoomForStep(nextIndex);
  }

  void _nextStep() {
    if (_currStepIndex + 1 < widget.spec.steps.length) {
      _goToStep(_currStepIndex + 1);
    } else {
      HapticFeedback.mediumImpact();
      Navigator.of(context).maybePop();
    }
  }

  void _prevStep() {
    if (_currStepIndex > 0) {
      _goToStep(_currStepIndex - 1);
    }
  }

  void _toggleGuides() {
    HapticFeedback.selectionClick();
    setState(() => _showGuides = !_showGuides);
  }

  void _toggleZoomMode() {
    HapticFeedback.selectionClick();
    setState(() => _autoZoomEnabled = !_autoZoomEnabled);
    _animateZoomForStep(_currStepIndex);
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.spec.steps;
    final currentStep = steps[_currStepIndex.clamp(0, steps.length - 1)];

    return Scaffold(
      backgroundColor: _bgCanvas,
      body: SafeArea(
        child: _isBaking
            ? _buildBakingState()
            : _bakeError != null || _baked == null
                ? _buildErrorState()
                : _buildPlayer(currentStep, steps.length),
      ),
    );
  }

  Widget _buildBakingState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 28),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_cardCreamTop, _cardCreamBottom],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _biscuitShelf.withValues(alpha: 0.7)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x16382321),
                  blurRadius: 24,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.8,
                    color: _accentRose,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Mapping facial placement',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: _inkEspresso,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Preparing ${widget.spec.steps.length} guided steps for ${widget.spec.title}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: _inkMuted,
                        height: 1.4,
                      ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_cardCreamTop, _cardCreamBottom],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _biscuitShelf),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.face_retouching_off_rounded,
                  size: 36, color: _accentRose),
              const SizedBox(height: 12),
              const Text(
                'Could not map facial landmarks',
                style: TextStyle(
                  color: _inkEspresso,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _bakeError ?? 'Please try again with a clear front-facing photo.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _inkMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _milkyRose,
                  foregroundColor: _inkEspresso,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Go Back',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayer(ExploreLookStep currentStep, int totalSteps) {
    final baked = _baked!;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Live 60fps MediaPipe Canvas
        AnimatedBuilder(
          animation: Listenable.merge([
            _crossFadeController,
            _zoomController,
            _guideAnimController,
          ]),
          builder: (context, _) {
            return CustomPaint(
              painter: ExploreRoutinePainter(
                baked: baked,
                currentStep: currentStep,
                prevStepIndex: _prevStepIndex,
                currStepIndex: _currStepIndex,
                totalSteps: totalSteps,
                transitionT: _crossFadeController.value,
                animPhase: _guideAnimController.value,
                zoomFactor: _currentZoom,
                zoomFocusNorm: _currentFocus,
                showGuides: _showGuides,
                peekBare: _peekBare,
                peekFinal: _peekFinal,
              ),
              child: const SizedBox.expand(),
            );
          },
        ),

        // 2. Invisible Left/Right Stories Tap Zones
        Positioned.fill(
          top: 96,
          bottom: 220,
          child: Row(
            children: [
              Expanded(
                flex: 35,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _prevStep,
                ),
              ),
              Expanded(
                flex: 65,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _nextStep,
                ),
              ),
            ],
          ),
        ),

        // 3. Top Stories Progress Bar + Controls
        Positioned(
          top: 10,
          left: 14,
          right: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SegmentedStoryProgress(
                totalSteps: totalSteps,
                currentIndex: _currStepIndex,
                onTapSegment: _goToStep,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _TopGlassButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.spec.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(
                            color: Color(0x991C1210),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                  _TopGlassChip(
                    icon: _showGuides
                        ? Icons.gesture_rounded
                        : Icons.visibility_off_rounded,
                    label: _showGuides ? 'Guides On' : 'Guides Off',
                    active: _showGuides,
                    onTap: _toggleGuides,
                  ),
                  const SizedBox(width: 6),
                  _TopGlassChip(
                    icon: _autoZoomEnabled
                        ? Icons.center_focus_strong_rounded
                        : Icons.fit_screen_rounded,
                    label: _autoZoomEnabled ? 'Zoom: Auto' : 'Zoom: Full',
                    active: _autoZoomEnabled,
                    onTap: _toggleZoomMode,
                  ),
                ],
              ),
            ],
          ),
        ),

        // 4. Peek Pills (BARE / 100%) + Bottom Movement Card
        Positioned(
          left: 14,
          right: 14,
          bottom: 14,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _PeekPill(
                    label: 'BARE',
                    active: _peekBare,
                    onHoldChanged: (down) => setState(() => _peekBare = down),
                  ),
                  const SizedBox(width: 8),
                  _PeekPill(
                    label: '100%',
                    active: _peekFinal,
                    onHoldChanged: (down) => setState(() => _peekFinal = down),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _MovementStepCard(
                step: currentStep,
                stepIndex: _currStepIndex,
                totalSteps: totalSteps,
                onPrev: _currStepIndex > 0 ? _prevStep : null,
                onNext: _nextStep,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentedStoryProgress extends StatelessWidget {
  const _SegmentedStoryProgress({
    required this.totalSteps,
    required this.currentIndex,
    required this.onTapSegment,
  });

  final int totalSteps;
  final int currentIndex;
  final ValueChanged<int> onTapSegment;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalSteps, (index) {
        final isCompleted = index < currentIndex;
        final isCurrent = index == currentIndex;
        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTapSegment(index),
            child: Padding(
              padding: EdgeInsets.only(right: index == totalSteps - 1 ? 0 : 4),
              child: Container(
                height: 3.5,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: isCurrent
                      ? const Color(0xFFF09EB7)
                      : isCompleted
                          ? Colors.white.withValues(alpha: 0.92)
                          : Colors.white.withValues(alpha: 0.34),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _TopGlassButton extends StatelessWidget {
  const _TopGlassButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0x66221614),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
        ),
      ),
    );
  }
}

class _TopGlassChip extends StatelessWidget {
  const _TopGlassChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: active
                  ? const Color(0xCC382321)
                  : const Color(0x66221614),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: active
                    ? const Color(0xFFF09EB7).withValues(alpha: 0.85)
                    : Colors.white.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 13.5,
                  color: active ? const Color(0xFFF09EB7) : Colors.white,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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

class _PeekPill extends StatelessWidget {
  const _PeekPill({
    required this.label,
    required this.active,
    required this.onHoldChanged,
  });

  final String label;
  final bool active;
  final ValueChanged<bool> onHoldChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        onHoldChanged(true);
      },
      onTapUp: (_) => onHoldChanged(false),
      onTapCancel: () => onHoldChanged(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFFE0537E)
              : const Color(0xB3281A18),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
                ? Colors.white
                : Colors.white.withValues(alpha: 0.28),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }
}

class _MovementStepCard extends StatelessWidget {
  const _MovementStepCard({
    required this.step,
    required this.stepIndex,
    required this.totalSteps,
    required this.onPrev,
    required this.onNext,
  });

  final ExploreLookStep step;
  final int stepIndex;
  final int totalSteps;
  final VoidCallback? onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final isLast = stepIndex == totalSteps - 1;

    return Container(
      decoration: BoxDecoration(
        color: _ExploreRoutineScreenState._biscuitShelf,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x281D1210),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.only(bottom: 3),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _ExploreRoutineScreenState._cardCreamTop,
              _ExploreRoutineScreenState._cardCreamBottom,
            ],
          ),
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: Colors.white.withValues(alpha: 0.72)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _ExploreRoutineScreenState._accentRose
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'STEP ${step.stepNumber} OF $totalSteps · ${step.kicker.toUpperCase()}',
                    style: const TextStyle(
                      color: _ExploreRoutineScreenState._accentRose,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              step.title,
              style: const TextStyle(
                color: _ExploreRoutineScreenState._inkEspresso,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 8),
            if (step.subCues.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < step.subCues.length; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 5),
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: _ExploreRoutineScreenState._accentRose,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${step.subCues[i].label}: ',
                                  style: const TextStyle(
                                    color:
                                        _ExploreRoutineScreenState._inkEspresso,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    height: 1.38,
                                  ),
                                ),
                                TextSpan(
                                  text: step.subCues[i].instruction,
                                  style: const TextStyle(
                                    color: _ExploreRoutineScreenState._inkMuted,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    height: 1.38,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              )
            else
              Text(
                step.movementCue,
                style: const TextStyle(
                  color: _ExploreRoutineScreenState._inkMuted,
                  fontSize: 13.5,
                  height: 1.42,
                  fontWeight: FontWeight.w500,
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (onPrev != null) ...[
                  SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: onPrev,
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            _ExploreRoutineScreenState._inkEspresso,
                        side: const BorderSide(
                          color: _ExploreRoutineScreenState._biscuitShelf,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: const Text(
                        'Prev',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: _ExploreRoutineScreenState._milkyRoseShelf,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.only(bottom: 3),
                    child: ElevatedButton(
                      onPressed: onNext,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _ExploreRoutineScreenState._milkyRose,
                        foregroundColor:
                            _ExploreRoutineScreenState._inkEspresso,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: Text(
                        isLast ? 'Finish Look' : 'Next Step',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
