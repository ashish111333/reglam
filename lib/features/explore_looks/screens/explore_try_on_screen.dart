import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../models/selfie_calibration.dart';
import '../../../services/selfie_scan_service.dart';
import '../../../services/try_on_service.dart';
import '../../../widgets/wavy_blur_try_on_overlay.dart';
import '../models/explore_look_models.dart';
import 'explore_routine_screen.dart';

/// Explore Try-On flow matching Scan Look's experience:
/// 1. Shows the user's selfie under [WavyBlurTryOnOverlay] while generating.
/// 2. Reveals the final Try-On image with hold-to-compare Original toggle.
/// 3. Provides the **Glam Routine** CTA button to launch [ExploreRoutineScreen].
class ExploreTryOnScreen extends StatefulWidget {
  const ExploreTryOnScreen({
    super.key,
    required this.beforeBytes,
    required this.spec,
  });

  final Uint8List beforeBytes;
  final ExploreLookSpec spec;

  static Future<void> open(
    BuildContext context, {
    required Uint8List beforeBytes,
    required ExploreLookSpec spec,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ExploreTryOnScreen(
          beforeBytes: beforeBytes,
          spec: spec,
        ),
      ),
    );
  }

  @override
  State<ExploreTryOnScreen> createState() => _ExploreTryOnScreenState();
}

class _ExploreTryOnScreenState extends State<ExploreTryOnScreen> {
  static const Color _bgCanvas = Color(0xFFF6F3EF);
  static const Color _inkEspresso = Color(0xFF382321);
  static const Color _inkMuted = Color(0xFF705853);
  static const Color _biscuitShelf = Color(0xFFD8CABF);
  static const Color _milkyRose = Color(0xFFF09EB7);
  static const Color _milkyRoseShelf = Color(0xFFBF617E);
  static const Color _accentRose = Color(0xFFE0537E);

  final ImagePicker _picker = ImagePicker();

  late Uint8List _beforeBytes;
  Uint8List? _afterBytes;
  bool _isGenerating = true;
  bool _showOriginal = false;
  String _statusText = 'Scanning your selfie features...';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _beforeBytes = widget.beforeBytes;
    _runTryOn();
  }

  Future<void> _runTryOn() async {
    setState(() {
      _isGenerating = true;
      _errorMessage = null;
      _statusText = 'Scanning your selfie features...';
    });

    try {
      SelfieCalibration? calibration;
      try {
        final scan = await SelfieScanService().analyzeUserSelfie(
          selfieBytes: _beforeBytes,
        );
        calibration = scan.toCalibration();
      } catch (_) {
        // Proceed gracefully even if selfie scan has a transient hiccup.
      }

      if (!mounted) return;
      setState(() {
        _statusText = 'Applying ${widget.spec.title}...';
      });

      final resultBytes = await TryOnService().generateTryOn(
        selfieBytes: _beforeBytes,
        dynamicMakeupBlock: widget.spec.dynamicMakeupBlock,
        calibration: calibration,
        bypassProCheckInDebug: true,
      );

      if (!mounted) return;
      setState(() {
        _afterBytes = resultBytes;
        _isGenerating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _pickAnotherSelfie() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _beforeBytes = bytes;
      _afterBytes = null;
      _showOriginal = false;
    });
    await _runTryOn();
  }

  void _openGlamRoutine() {
    final after = _afterBytes;
    if (after == null) return;
    HapticFeedback.mediumImpact();
    ExploreRoutineScreen.open(
      context,
      beforeBytes: _beforeBytes,
      afterBytes: after,
      spec: widget.spec,
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayBytes =
        (_afterBytes != null && !_showOriginal) ? _afterBytes! : _beforeBytes;

    return Scaffold(
      backgroundColor: _bgCanvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Bar
              Row(
                children: [
                  _CircleNavButton(
                    icon: LucideIcons.arrowLeft,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.spec.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _inkEspresso,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          _isGenerating
                              ? 'Virtual Try-On'
                              : _afterBytes != null
                                  ? 'Try-On Ready · ${widget.spec.steps.length}-Step Guide'
                                  : 'Try-On',
                          style: const TextStyle(
                            color: _inkMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_afterBytes != null && !_isGenerating)
                    GestureDetector(
                      onTapDown: (_) {
                        HapticFeedback.lightImpact();
                        setState(() => _showOriginal = true);
                      },
                      onTapUp: (_) => setState(() => _showOriginal = false),
                      onTapCancel: () => setState(() => _showOriginal = false),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _showOriginal ? _accentRose : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _showOriginal ? _accentRose : _biscuitShelf,
                          ),
                        ),
                        child: Text(
                          _showOriginal ? 'ORIGINAL' : 'HOLD: BARE',
                          style: TextStyle(
                            color: _showOriginal ? Colors.white : _inkEspresso,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Portrait Preview Card (with WavyBlurTryOnOverlay while generating)
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x18382321),
                        blurRadius: 24,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Subtle blurred ambient fill behind contain portrait
                        ImageFiltered(
                          imageFilter:
                              ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                          child: Opacity(
                            opacity: _isGenerating ? 0.78 : 0.45,
                            child: Image.memory(
                              displayBytes,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Center(
                          child: Image.memory(
                            displayBytes,
                            fit: BoxFit.contain,
                          ),
                        ),
                        if (_isGenerating) const WavyBlurTryOnOverlay(),
                        if (_isGenerating)
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xB8382321),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.24),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: _milkyRose,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        _statusText,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (_errorMessage != null && !_isGenerating)
                          Center(
                            child: Container(
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xF5F6EFE8),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: _biscuitShelf),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: _accentRose,
                                    size: 32,
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'Could not generate try-on',
                                    style: TextStyle(
                                      color: _inkEspresso,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _errorMessage!,
                                    textAlign: TextAlign.center,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _inkMuted,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  ElevatedButton(
                                    onPressed: _runTryOn,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _milkyRose,
                                      foregroundColor: _inkEspresso,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text(
                                      'Retry',
                                      style: TextStyle(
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
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Bottom Action Bar (Glam Routine CTA + New Selfie)
              if (_afterBytes != null && !_isGenerating)
                Row(
                  children: [
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _pickAnotherSelfie,
                        icon: const Icon(LucideIcons.imagePlus, size: 18),
                        label: const Text(
                          'New Selfie',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _inkEspresso,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: _biscuitShelf),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: _milkyRoseShelf,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.only(bottom: 3),
                        child: ElevatedButton.icon(
                          onPressed: _openGlamRoutine,
                          icon: const Icon(LucideIcons.sparkles, size: 18),
                          label: const Text(
                            'Glam Routine',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _milkyRose,
                            foregroundColor: _inkEspresso,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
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
      ),
    );
  }
}

class _CircleNavButton extends StatelessWidget {
  const _CircleNavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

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
          border: Border.all(color: const Color(0xFFD8CABF)),
        ),
        child: Icon(icon, size: 19, color: const Color(0xFF382321)),
      ),
    );
  }
}
