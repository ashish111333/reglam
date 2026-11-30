import 'package:flutter/material.dart';

/// Single beginner-friendly text step in a ReGlam routine.
class GlamRoutineStep {
  final int stepNumber;
  final String kicker;
  final String title;
  final String whereToApply;
  final String action;
  final String tool;
  final String shadeName;
  final String shadeHex;
  final String mistake;
  final String fix;
  final String hack;
  final String productMatchName;

  const GlamRoutineStep({
    required this.stepNumber,
    required this.kicker,
    required this.title,
    required this.whereToApply,
    required this.action,
    required this.tool,
    required this.shadeName,
    required this.shadeHex,
    required this.mistake,
    required this.fix,
    required this.hack,
    required this.productMatchName,
  });

  Color get shadeColor => _parseHexColor(shadeHex);

  GlamRoutineStep copyWith({
    int? stepNumber,
    String? kicker,
    String? title,
    String? whereToApply,
    String? action,
    String? tool,
    String? shadeName,
    String? shadeHex,
    String? mistake,
    String? fix,
    String? hack,
    String? productMatchName,
  }) {
    return GlamRoutineStep(
      stepNumber: stepNumber ?? this.stepNumber,
      kicker: kicker ?? this.kicker,
      title: title ?? this.title,
      whereToApply: whereToApply ?? this.whereToApply,
      action: action ?? this.action,
      tool: tool ?? this.tool,
      shadeName: shadeName ?? this.shadeName,
      shadeHex: shadeHex ?? this.shadeHex,
      mistake: mistake ?? this.mistake,
      fix: fix ?? this.fix,
      hack: hack ?? this.hack,
      productMatchName: productMatchName ?? this.productMatchName,
    );
  }

  factory GlamRoutineStep.fromJson(
    Map<String, dynamic> json, {
    required int fallbackIndex,
    required int totalCount,
  }) {
    final stepNumber =
        (json['stepNumber'] as num?)?.toInt() ?? (fallbackIndex + 1);
    return GlamRoutineStep(
      stepNumber: stepNumber,
      kicker: _cleanString(
        json['kicker'],
        'Step $stepNumber of $totalCount',
      ),
      title: _cleanString(json['title'], 'Step $stepNumber'),
      whereToApply: _cleanString(
        json['whereToApply'],
        'Follow the matching area shown on your Try-On preview.',
      ),
      action: _cleanString(
        json['action'],
        'Tap product lightly onto the skin and blend edges softly.',
      ),
      tool: _cleanString(json['tool'], 'Fluffy Brush or Fingertips'),
      shadeName: _cleanString(json['shadeName'], 'Calibrated Shade'),
      shadeHex: _normalizeHex(json['shadeHex']?.toString()),
      mistake: _cleanString(
        json['mistake'],
        'Using too much product on the first swipe before blending.',
      ),
      fix: _cleanString(
        json['fix'],
        'Tap lightly over harsh edges with a clean sponge or finger.',
      ),
      hack: _cleanString(
        json['hack'],
        'Warm a tiny dot on the back of your hand and press in with your ring finger.',
      ),
      productMatchName: _cleanString(
        json['productMatchName'],
        'Build-and-blend formula in your calibrated shade',
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'stepNumber': stepNumber,
    'kicker': kicker,
    'title': title,
    'whereToApply': whereToApply,
    'action': action,
    'tool': tool,
    'shadeName': shadeName,
    'shadeHex': shadeHex,
    'mistake': mistake,
    'fix': fix,
    'hack': hack,
    'productMatchName': productMatchName,
  };
}

/// Complete 5–6 step text-based Glam Routine plan.
class GlamRoutinePlan {
  final String lookTitle;
  final List<GlamRoutineStep> steps;
  final String? inferenceSource;

  const GlamRoutinePlan({
    required this.lookTitle,
    required this.steps,
    this.inferenceSource,
  });

  GlamRoutinePlan copyWith({
    String? lookTitle,
    List<GlamRoutineStep>? steps,
    String? inferenceSource,
  }) {
    return GlamRoutinePlan(
      lookTitle: lookTitle ?? this.lookTitle,
      steps: steps ?? this.steps,
      inferenceSource: inferenceSource ?? this.inferenceSource,
    );
  }

  factory GlamRoutinePlan.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'] as List<dynamic>? ?? const [];
    final rawMaps = rawSteps.whereType<Map<String, dynamic>>().toList();
    if (rawMaps.isEmpty) {
      return GlamRoutinePlan.fallback(
        lookTitle: json['lookTitle']?.toString(),
      );
    }

    final capped = rawMaps.take(6).toList();
    final total = capped.length;
    final parsed = <GlamRoutineStep>[];
    for (var i = 0; i < total; i++) {
      var step = GlamRoutineStep.fromJson(
        capped[i],
        fallbackIndex: i,
        totalCount: total,
      );
      if (step.stepNumber != i + 1) {
        step = step.copyWith(stepNumber: i + 1);
      }
      parsed.add(step);
    }

    return GlamRoutinePlan(
      lookTitle: _cleanString(json['lookTitle'], 'Your Custom Glam'),
      steps: List<GlamRoutineStep>.unmodifiable(parsed),
    );
  }

  /// Safe, prompt-aware 6-step beginner fallback if JSON generation is unavailable.
  factory GlamRoutinePlan.fallback({
    String? lookTitle,
    String? nbMakeupPrompt,
  }) {
    final prompt = nbMakeupPrompt ?? '';
    final hexes = _extractHexes(prompt);
    String hexAt(int i, String fallback) =>
        i < hexes.length ? hexes[i] : fallback;

    final hasLinerWing = RegExp(
      r'wing|cat[- ]eye|siren|liner',
      caseSensitive: false,
    ).hasMatch(prompt);
    final isIgari = RegExp(
      r'igari|douyin|under[- ]?eye blush',
      caseSensitive: false,
    ).hasMatch(prompt);
    final hasGloss = RegExp(
      r'gloss|glass|oil',
      caseSensitive: false,
    ).hasMatch(prompt);

    final resolvedTitle = _cleanString(lookTitle, 'Custom Glam Routine');
    return GlamRoutinePlan(
      lookTitle: resolvedTitle,
      steps: [
        GlamRoutineStep(
          stepNumber: 1,
          kicker: 'Step 1 of 6 • Prep & Base',
          title: 'Prep & Even Skin',
          whereToApply: 'Under eyes, center of forehead, chin, and any redness.',
          action:
              'Start with moisturizer so skin feels smooth. Tap small dots of concealer under your eyes and gently bounce to blend.',
          tool: 'Damp Sponge or Ring Finger',
          shadeName: 'Skin-True Base',
          shadeHex: hexAt(0, '#E2BE9F'),
          mistake: 'Dragging your sponge across the skin instead of tapping.',
          fix: 'Tap softly over any streaks with a clean corner of your sponge.',
          hack: 'Dot product on the back of your hand first so you never apply too much at once.',
          productMatchName: 'Lightweight Satin Concealer & Hydrating Prep',
        ),
        GlamRoutineStep(
          stepNumber: 2,
          kicker: 'Step 2 of 6 • Cheeks',
          title: isIgari ? 'High Cheek Flush' : 'Soft Lifted Blush',
          whereToApply: isIgari
              ? 'Right under your eyes across the upper cheeks and a tiny touch on the nose.'
              : 'On the upper part of your cheeks, angled slightly up toward your hairline.',
          action:
              'Tap a tiny amount of blush onto your cheeks and blend upward in small gentle taps until edges disappear.',
          tool: 'Fluffy Cheek Brush or Fingers',
          shadeName: 'Harmonic Cheek Flush',
          shadeHex: hexAt(1, '#D87D8C'),
          mistake: 'Placing blush too low near your nostrils, which drags the face down.',
          fix: 'Tap your base sponge lightly underneath the blush to lift the shape back up.',
          hack: 'Smile gently, tap cream blush on with two fingers, and pat outward.',
          productMatchName: 'Sheer Buildable Cream Blush',
        ),
        GlamRoutineStep(
          stepNumber: 3,
          kicker: 'Step 3 of 6 • Eyes',
          title: 'Soft Eye Shading',
          whereToApply: 'In the fold above your eyelid and the outer corner.',
          action:
              'Look straight into the mirror and sweep soft shadow back and forth through your eyelid fold for gentle depth.',
          tool: 'Soft Blending Brush',
          shadeName: 'Soft Crease Shade',
          shadeHex: hexAt(2, '#8F6A58'),
          mistake: 'Putting dark shadow too close to your nose or up into the brow.',
          fix: 'Swirl a clean fluffy brush over just the top edge to soften it.',
          hack: 'Keep both eyes open while blending so you can see where your natural fold sits.',
          productMatchName: 'Soft Velvet Matte Eyeshadow',
        ),
        GlamRoutineStep(
          stepNumber: 4,
          kicker: 'Step 4 of 6 • Shine & Lashes',
          title: hasLinerWing ? 'Lid Glow & Wing' : 'Lid Glow & Lashes',
          whereToApply: 'Center of your eyelid, inner eye corner, and top lashes.',
          action: hasLinerWing
              ? 'Press shimmer onto the center of your eyelid, draw a tiny flick at the outer corner, and curl lashes.'
              : 'Tap shimmer onto the middle of your eyelid, add a bright dot at the inner corner, and coat lashes.',
          tool: hasLinerWing ? 'Finger + Fine Liner + Lash Curler' : 'Ring Finger + Mascara',
          shadeName: 'Lid Shine & Lash Ink',
          shadeHex: hexAt(3, '#2E1F21'),
          mistake: 'Pulling your eyelid sideways while drawing liner, which makes the wing crooked.',
          fix: 'Dip a pointed cotton swab in micellar water or concealer to sharpen the bottom edge.',
          hack: 'Your ring finger presses shimmer onto the lid way better than a brush.',
          productMatchName: 'Satin Lid Shimmer & Defining Mascara',
        ),
        GlamRoutineStep(
          stepNumber: 5,
          kicker: 'Step 5 of 6 • Brows',
          title: 'Fluffy Natural Brows',
          whereToApply: 'Through your brow hairs, focusing lightly on any sparse tail gaps.',
          action:
              'Brush your brow hairs upward with a spoolie, then fill tiny hair-like strokes only where brows look thin.',
          tool: 'Spoolie + Thin Brow Pencil',
          shadeName: 'Natural Brow Tint',
          shadeHex: hexAt(4, '#4A3830'),
          mistake: 'Drawing a heavy square box at the inner front of your brows.',
          fix: 'Comb upward with a clean spoolie to break up extra pigment.',
          hack: 'Swipe clear brow gel upward last to lock hairs in place all day.',
          productMatchName: 'Micro Brow Pencil & Clear Brow Gel',
        ),
        GlamRoutineStep(
          stepNumber: 6,
          kicker: 'Step 6 of 6 • Lips',
          title: hasGloss ? 'Shape & Gloss Lips' : 'Soft Blended Lips',
          whereToApply: 'Along your natural lip border and right in the center of both lips.',
          action:
              'Trace the V-dip at the top of your lip and outer border softly, then dab color in the center and press lips together.',
          tool: hasGloss ? 'Lip Liner + Gloss Wand' : 'Lip Liner + Fingertip',
          shadeName: 'Signature Lip Shade',
          shadeHex: hexAt(5, '#9A4858'),
          mistake: 'Overdrawing way outside the side corners of your mouth.',
          fix: 'Keep liner right on your real lip line at the corners and blur inward with a finger.',
          hack: 'Tap lipstick into the center with one finger for an effortless blurred finish.',
          productMatchName: hasGloss
              ? 'Creamy Lip Liner & Cushion Lip Gloss'
              : 'Creamy Lip Liner & Velvet Lip Tint',
        ),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'lookTitle': lookTitle,
    'steps': steps.map((e) => e.toJson()).toList(),
  };
}

String _cleanString(dynamic value, String fallback) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

String _normalizeHex(String? raw) {
  if (raw == null) return '#C98386';
  final m = RegExp(r'#?([0-9a-fA-F]{6})').firstMatch(raw.trim());
  if (m == null) return '#C98386';
  return '#${m.group(1)!.toUpperCase()}';
}

Color _parseHexColor(String hex) {
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  }
  return const Color(0xFFC98386);
}

List<String> _extractHexes(String text) {
  final matches = RegExp(r'#[0-9a-fA-F]{6}\b').allMatches(text);
  final result = <String>[];
  for (final m in matches) {
    final hex = m.group(0)!.toUpperCase();
    if (!result.contains(hex) && hex != '#0A0A0A') {
      result.add(hex);
    }
  }
  return result;
}
