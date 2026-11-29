import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Strict cumulative mask regions unlocked step-by-step on top of [beforeImage].
enum MaskRegion {
  baseComplexion,
  cheeksBlush,
  eyeCreaseSmoke,
  eyeLidAndLiner,
  brows,
  lips,
  fullFinal;

  static MaskRegion? tryParse(String? raw) {
    if (raw == null) return null;
    final norm = raw.trim().toLowerCase();
    for (final value in MaskRegion.values) {
      if (value.name.toLowerCase() == norm) return value;
    }
    return null;
  }
}

/// Strict finite set of MediaPipe-anchored visual coaching animations.
enum GuideAnimationType {
  // Complexion
  underEyeConcealerTap,
  cheekHollowContourSweep,
  foreheadBronzeArc,
  noseContourAndHighlight,

  // Cheeks
  blushDrapeUpTemple,
  blushApplesTap,
  blushUnderEyeIgari,
  blushNoseBridgeKiss,

  // Eyes (Shadow)
  creaseWindshieldWiper,
  outerVTap,
  innerLidShimmerTap,
  lowerLashSmudge,
  aegyoSalHighlight,

  // Eyes (Liner)
  softOuterWingFlick,
  sirenInnerAndOuterWing,
  puppyDownwardWing,
  tightlineTrace,

  // Brows & Lashes
  browFeatherUpArrows,
  browArchTailSculpt,
  outerLashCurlLift,

  // Lips
  lipPerimeterOutlineTrace,
  lipCenterOmbreTap,
  lipGlossCenterPulse;

  static GuideAnimationType? tryParse(String? raw) {
    if (raw == null) return null;
    final norm = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    for (final value in GuideAnimationType.values) {
      if (value.name.toLowerCase() == norm) return value;
    }
    if (norm.contains('siren') || norm.contains('fox')) {
      return GuideAnimationType.sirenInnerAndOuterWing;
    }
    if (norm.contains('puppy') || norm.contains('downward')) {
      return GuideAnimationType.puppyDownwardWing;
    }
    if (norm.contains('wing') || norm.contains('flick')) {
      return GuideAnimationType.softOuterWingFlick;
    }
    if (norm.contains('tightline') || norm.contains('waterline')) {
      return GuideAnimationType.tightlineTrace;
    }
    if (norm.contains('aegyo')) return GuideAnimationType.aegyoSalHighlight;
    if (norm.contains('igari')) return GuideAnimationType.blushUnderEyeIgari;
    if (norm.contains('nose') && norm.contains('blush')) {
      return GuideAnimationType.blushNoseBridgeKiss;
    }
    if (norm.contains('apple')) return GuideAnimationType.blushApplesTap;
    if (norm.contains('drape') || norm.contains('temple')) {
      return GuideAnimationType.blushDrapeUpTemple;
    }
    if (norm.contains('gloss')) return GuideAnimationType.lipGlossCenterPulse;
    if (norm.contains('ombre')) return GuideAnimationType.lipCenterOmbreTap;
    if (norm.contains('lip') && norm.contains('line')) {
      return GuideAnimationType.lipPerimeterOutlineTrace;
    }
    return null;
  }
}

/// Camera zoom framing mode per routine step.
enum ZoomTarget {
  full,
  eye,
  lip;

  static ZoomTarget parse(String? raw) {
    final norm = raw?.trim().toLowerCase() ?? '';
    for (final value in ZoomTarget.values) {
      if (value.name == norm) return value;
    }
    return ZoomTarget.full;
  }
}

/// Single step in a look-specific, beginner-friendly ReGlam routine.
class GlamRoutineStep {
  final int stepNumber;
  final String kicker;
  final String title;
  final String action;
  final String tool;
  final String shadeName;
  final String shadeHex;
  final ZoomTarget zoomTarget;
  final List<MaskRegion> revealRegions;
  final List<GuideAnimationType> animations;
  final String mistake;
  final String fix;
  final String hack;
  final String productMatchName;

  const GlamRoutineStep({
    required this.stepNumber,
    required this.kicker,
    required this.title,
    required this.action,
    required this.tool,
    required this.shadeName,
    required this.shadeHex,
    required this.zoomTarget,
    required this.revealRegions,
    required this.animations,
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
    String? action,
    String? tool,
    String? shadeName,
    String? shadeHex,
    ZoomTarget? zoomTarget,
    List<MaskRegion>? revealRegions,
    List<GuideAnimationType>? animations,
    String? mistake,
    String? fix,
    String? hack,
    String? productMatchName,
  }) {
    return GlamRoutineStep(
      stepNumber: stepNumber ?? this.stepNumber,
      kicker: kicker ?? this.kicker,
      title: title ?? this.title,
      action: action ?? this.action,
      tool: tool ?? this.tool,
      shadeName: shadeName ?? this.shadeName,
      shadeHex: shadeHex ?? this.shadeHex,
      zoomTarget: zoomTarget ?? this.zoomTarget,
      revealRegions: revealRegions ?? this.revealRegions,
      animations: animations ?? this.animations,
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
    final rawRegions = json['revealRegions'] as List<dynamic>? ?? const [];
    final parsedRegions = <MaskRegion>[];
    for (final entry in rawRegions) {
      final parsed = MaskRegion.tryParse(entry?.toString());
      if (parsed != null && !parsedRegions.contains(parsed)) {
        parsedRegions.add(parsed);
      }
    }
    if (parsedRegions.isEmpty) {
      parsedRegions.add(_defaultRegionForIndex(fallbackIndex, totalCount));
    }

    final rawAnims = json['animations'] as List<dynamic>? ?? const [];
    final parsedAnims = <GuideAnimationType>[];
    for (final entry in rawAnims) {
      final parsed = GuideAnimationType.tryParse(entry?.toString());
      if (parsed != null && !parsedAnims.contains(parsed)) {
        parsedAnims.add(parsed);
      }
    }
    if (parsedAnims.isEmpty) {
      parsedAnims.addAll(_defaultAnimationsForRegions(parsedRegions));
    }

    final title = _cleanString(json['title'], 'Step $stepNumber');
    final action = _cleanString(
      json['action'],
      'Blend softly following the animated face guides until seamless.',
    );

    _syncAnimationsWithAction(
      animations: parsedAnims,
      regions: parsedRegions,
      action: action,
    );

    return GlamRoutineStep(
      stepNumber: stepNumber,
      kicker: _cleanString(
        json['kicker'],
        'Step $stepNumber of $totalCount',
      ),
      title: title,
      action: action,
      tool: _cleanString(json['tool'], 'Fluffy Brush'),
      shadeName: _cleanString(json['shadeName'], 'Calibrated Shade'),
      shadeHex: _normalizeHex(json['shadeHex']?.toString()),
      zoomTarget: ZoomTarget.parse(json['zoomTarget']?.toString()),
      revealRegions: parsedRegions,
      animations: parsedAnims,
      mistake: _cleanString(
        json['mistake'],
        'Applying too much product on the first swipe before blending edges.',
      ),
      fix: _cleanString(
        json['fix'],
        'Tap lightly with a clean dry sponge or finger to diffuse harsh edges.',
      ),
      hack: _cleanString(
        json['hack'],
        'Tap the product on with a ring finger using light pressing motions.',
      ),
      productMatchName: _cleanString(
        json['productMatchName'],
        'Build-and-blend creamy formula in your calibrated shade',
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'stepNumber': stepNumber,
    'kicker': kicker,
    'title': title,
    'action': action,
    'tool': tool,
    'shadeName': shadeName,
    'shadeHex': shadeHex,
    'zoomTarget': zoomTarget.name,
    'revealRegions': revealRegions.map((e) => e.name).toList(),
    'animations': animations.map((e) => e.name).toList(),
    'mistake': mistake,
    'fix': fix,
    'hack': hack,
    'productMatchName': productMatchName,
  };

  static MaskRegion _defaultRegionForIndex(int index, int totalCount) {
    if (index >= totalCount - 1) return MaskRegion.fullFinal;
    switch (index) {
      case 0:
        return MaskRegion.baseComplexion;
      case 1:
        return MaskRegion.cheeksBlush;
      case 2:
        return MaskRegion.eyeCreaseSmoke;
      case 3:
        return MaskRegion.eyeLidAndLiner;
      case 4:
        return MaskRegion.brows;
      default:
        return MaskRegion.lips;
    }
  }

  static List<GuideAnimationType> _defaultAnimationsForRegions(
    List<MaskRegion> regions,
  ) {
    if (regions.contains(MaskRegion.lips) ||
        regions.contains(MaskRegion.fullFinal)) {
      return const [
        GuideAnimationType.lipPerimeterOutlineTrace,
        GuideAnimationType.lipCenterOmbreTap,
      ];
    }
    if (regions.contains(MaskRegion.brows)) {
      return const [
        GuideAnimationType.browFeatherUpArrows,
        GuideAnimationType.browArchTailSculpt,
      ];
    }
    if (regions.contains(MaskRegion.eyeLidAndLiner)) {
      return const [
        GuideAnimationType.innerLidShimmerTap,
        GuideAnimationType.softOuterWingFlick,
      ];
    }
    if (regions.contains(MaskRegion.eyeCreaseSmoke)) {
      return const [
        GuideAnimationType.creaseWindshieldWiper,
        GuideAnimationType.outerVTap,
      ];
    }
    if (regions.contains(MaskRegion.cheeksBlush)) {
      return const [GuideAnimationType.blushDrapeUpTemple];
    }
    return const [
      GuideAnimationType.underEyeConcealerTap,
      GuideAnimationType.cheekHollowContourSweep,
    ];
  }

  /// Ensures techniques explicitly instructed in [action] (e.g., lip press/tap,
  /// gloss dab, nose kiss, lower lash smudge) always render matching guides.
  static void _syncAnimationsWithAction({
    required List<GuideAnimationType> animations,
    required List<MaskRegion> regions,
    required String action,
  }) {
    final text = action.toLowerCase();
    void ensure(GuideAnimationType type) {
      if (!animations.contains(type)) animations.add(type);
    }

    if (regions.contains(MaskRegion.lips) || regions.contains(MaskRegion.fullFinal)) {
      if (RegExp(r'trace|line|liner|outline|border|cupid').hasMatch(text)) {
        ensure(GuideAnimationType.lipPerimeterOutlineTrace);
      }
      if (RegExp(r'press|tap|dab|fill|pigment|stain|blur|ombr[eé]|center').hasMatch(text)) {
        ensure(GuideAnimationType.lipCenterOmbreTap);
      }
      if (RegExp(r'gloss|glass|oil|balm|shine|glaze').hasMatch(text)) {
        ensure(GuideAnimationType.lipGlossCenterPulse);
      }
    }

    if (regions.contains(MaskRegion.baseComplexion)) {
      if (RegExp(r'under[- ]?eye|brighten|conceal').hasMatch(text)) {
        ensure(GuideAnimationType.underEyeConcealerTap);
      }
      if (RegExp(r'cheek hollow|hollow|sculpt|contour').hasMatch(text)) {
        ensure(GuideAnimationType.cheekHollowContourSweep);
      }
      if (RegExp(r'forehead|temple|hairline|bronze').hasMatch(text)) {
        ensure(GuideAnimationType.foreheadBronzeArc);
      }
      if (RegExp(r'nose|bridge|high point').hasMatch(text)) {
        ensure(GuideAnimationType.noseContourAndHighlight);
      }
    }

    if (regions.contains(MaskRegion.cheeksBlush)) {
      if (RegExp(r'temple|drape|high on|upward').hasMatch(text)) {
        ensure(GuideAnimationType.blushDrapeUpTemple);
      }
      if (RegExp(r'apple|smile|rounded|center').hasMatch(text)) {
        ensure(GuideAnimationType.blushApplesTap);
      }
      if (RegExp(r'igari|under[- ]?eye').hasMatch(text)) {
        ensure(GuideAnimationType.blushUnderEyeIgari);
      }
      if (RegExp(r'nose|bridge').hasMatch(text)) {
        ensure(GuideAnimationType.blushNoseBridgeKiss);
      }
    }

    if (regions.contains(MaskRegion.eyeCreaseSmoke) ||
        regions.contains(MaskRegion.eyeLidAndLiner)) {
      if (RegExp(r'crease|transition|socket|above').hasMatch(text)) {
        ensure(GuideAnimationType.creaseWindshieldWiper);
      }
      if (RegExp(r'outer[- ]?v|outer corner').hasMatch(text)) {
        ensure(GuideAnimationType.outerVTap);
      }
      if (RegExp(r'lower lash|under lash|bottom lash').hasMatch(text)) {
        ensure(GuideAnimationType.lowerLashSmudge);
      }
      if (RegExp(r'aegyo').hasMatch(text)) {
        ensure(GuideAnimationType.aegyoSalHighlight);
      }
      if (RegExp(r'shimmer|glitter|pearl|sparkle|inner[- ]to[- ]center|inner corner|tear|lid').hasMatch(text)) {
        ensure(GuideAnimationType.innerLidShimmerTap);
      }
      if (RegExp(r'tightline|waterline').hasMatch(text)) {
        ensure(GuideAnimationType.tightlineTrace);
      }
      if (RegExp(r'siren|fox|inner beak').hasMatch(text)) {
        ensure(GuideAnimationType.sirenInnerAndOuterWing);
      } else if (RegExp(r'puppy|downward').hasMatch(text)) {
        ensure(GuideAnimationType.puppyDownwardWing);
      } else if (RegExp(r'wing|flick|liner').hasMatch(text)) {
        ensure(GuideAnimationType.softOuterWingFlick);
      }
      if (RegExp(r'lash|mascara|curl|flare|wispy').hasMatch(text)) {
        ensure(GuideAnimationType.outerLashCurlLift);
      }
    }

    if (regions.contains(MaskRegion.brows)) {
      if (RegExp(r'upward|feather|brush|gel|spoolie|front').hasMatch(text)) {
        ensure(GuideAnimationType.browFeatherUpArrows);
      }
      if (RegExp(r'arch|tail|sharpen|sculpt|frame').hasMatch(text)) {
        ensure(GuideAnimationType.browArchTailSculpt);
      }
    }
  }
}

/// Complete validated 5–6 step dynamic tutorial generated for a Try-On look.
class GlamRoutinePlan {
  final String lookTitle;
  final List<GlamRoutineStep> steps;

  const GlamRoutinePlan({
    required this.lookTitle,
    required this.steps,
  });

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

    // Guarantee the final step converges to 100% of aligned afterImage.
    final last = parsed.last;
    if (!last.revealRegions.contains(MaskRegion.fullFinal)) {
      parsed[parsed.length - 1] = last.copyWith(
        revealRegions: [...last.revealRegions, MaskRegion.fullFinal],
      );
    }

    return GlamRoutinePlan(
      lookTitle: _cleanString(json['lookTitle'], 'Your Custom Glam'),
      steps: List<GlamRoutineStep>.unmodifiable(parsed),
    );
  }

  /// Safe, prompt-aware 6-step fallback if JSON generation is unavailable.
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
    final isSiren = RegExp(
      r'siren|vamp|fox',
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
          kicker: 'Step 1 of 6 • Complexion',
          title: 'Smooth & Sculpt Base',
          action:
              'Tap concealer under your eyes and sweep subtle sculpt along cheekbone hollows.',
          tool: 'Damp Sponge',
          shadeName: 'Skin-True Base & Sculpt',
          shadeHex: hexAt(0, '#E2BE9F'),
          zoomTarget: ZoomTarget.full,
          revealRegions: const [MaskRegion.baseComplexion],
          animations: const [
            GuideAnimationType.underEyeConcealerTap,
            GuideAnimationType.cheekHollowContourSweep,
            GuideAnimationType.noseContourAndHighlight,
          ],
          mistake: 'Dragging sponge across the skin instead of bouncing lightly.',
          fix: 'Tap gently along the edges with a clean damp sponge.',
          hack: 'Warm two dots of concealer on the back of your hand and press in with your ring finger.',
          productMatchName: 'Skin-First Satin Concealer & Cream Sculpt',
        ),
        GlamRoutineStep(
          stepNumber: 2,
          kicker: 'Step 2 of 6 • Cheeks',
          title: isIgari ? 'High Under-Eye Flush' : 'Lifted Cheek Drape',
          action: isIgari
              ? 'Tap cream blush right below the under-eye and kiss a touch over the nose bridge.'
              : 'Tap blush onto the upper cheek and sweep upward toward your temples.',
          tool: 'Fluffy Cheek Brush',
          shadeName: 'Harmonic Cheek Flush',
          shadeHex: hexAt(1, '#D87D8C'),
          zoomTarget: ZoomTarget.full,
          revealRegions: const [MaskRegion.cheeksBlush],
          animations: isIgari
              ? const [
                  GuideAnimationType.blushUnderEyeIgari,
                  GuideAnimationType.blushNoseBridgeKiss,
                ]
              : const [
                  GuideAnimationType.blushDrapeUpTemple,
                  GuideAnimationType.blushApplesTap,
                ],
          mistake: 'Dropping blush below the nostril line, which pulls cheeks down.',
          fix: 'Tap a bit of base sponge beneath the blush edge to lift.',
          hack: 'Smile gently, tap cream blush with two fingertips, and feather back.',
          productMatchName: 'Sheer Serum Cream Blush',
        ),
        GlamRoutineStep(
          stepNumber: 3,
          kicker: 'Step 3 of 6 • Eyes',
          title: 'Build Soft Eye Depth',
          action:
              'Sweep transition shadow across the crease and tap slightly deeper tone into the outer V.',
          tool: 'Tapered Blending Brush',
          shadeName: 'Soft Crease Dimension',
          shadeHex: hexAt(2, '#8F6A58'),
          zoomTarget: ZoomTarget.eye,
          revealRegions: const [MaskRegion.eyeCreaseSmoke],
          animations: const [
            GuideAnimationType.creaseWindshieldWiper,
            GuideAnimationType.outerVTap,
            GuideAnimationType.lowerLashSmudge,
          ],
          mistake: 'Starting with heavy pigment right at the inner corner.',
          fix: 'Swirl a clean fluffy brush over just the top edge to soften.',
          hack: 'Keep eyes open looking straight ahead to map your natural crease line.',
          productMatchName: 'Micro-Milled Velvet Matte Transition Shadow',
        ),
        GlamRoutineStep(
          stepNumber: 4,
          kicker: 'Step 4 of 6 • Liner & Glow',
          title: isSiren ? 'Siren Lid & Wing' : 'Brighten Lid & Lash',
          action: isSiren
              ? 'Press lid sheen at center and trace a sharp lifted wing plus subtle inner corner beak.'
              : 'Tap shimmer onto the lid center, trace lash line pigment, and lift outer lashes.',
          tool: hasLinerWing ? 'Fine Angled Liner + Finger' : 'Finger + Lash Curler',
          shadeName: 'Shimmer & Lash Definition',
          shadeHex: hexAt(3, '#2E1F21'),
          zoomTarget: ZoomTarget.eye,
          revealRegions: const [MaskRegion.eyeLidAndLiner],
          animations: [
            GuideAnimationType.innerLidShimmerTap,
            if (isSiren)
              GuideAnimationType.sirenInnerAndOuterWing
            else
              GuideAnimationType.softOuterWingFlick,
            GuideAnimationType.outerLashCurlLift,
          ],
          mistake: 'Pulling the eyelid tight while drawing the outer wing.',
          fix: 'Clean beneath the wing tip with a pointed cotton swab and concealer.',
          hack: 'Press metallic shimmer onto the center lid directly with your ring finger.',
          productMatchName: 'Pearl Satin Shadow & Precision Gel Liner',
        ),
        GlamRoutineStep(
          stepNumber: 5,
          kicker: 'Step 5 of 6 • Brows',
          title: 'Feather & Define Brows',
          action:
              'Brush brow hairs upward and add airy hair-like strokes just through the arch and tail.',
          tool: 'Spoolie + Micro Brow Pencil',
          shadeName: 'Natural Brow Tint',
          shadeHex: hexAt(4, '#4A3830'),
          zoomTarget: ZoomTarget.eye,
          revealRegions: const [MaskRegion.brows],
          animations: const [
            GuideAnimationType.browFeatherUpArrows,
            GuideAnimationType.browArchTailSculpt,
          ],
          mistake: 'Blocking in the inner brow too darkly or squarely.',
          fix: 'Comb upward with a clean spoolie to break up excess pigment.',
          hack: 'Clear hair gel on an old mascara wand sets brows just like brow lamination.',
          productMatchName: 'Micro-Tip Brow Pencil & Clear Sculpt Gel',
        ),
        GlamRoutineStep(
          stepNumber: 6,
          kicker: 'Step 6 of 6 • Lips',
          title: hasGloss ? 'Contour & Glaze Lips' : 'Shape & Fill Lips',
          action:
              'Trace the cupid’s bow and outer border, tap color into the center, and finish smoothly.',
          tool: hasGloss ? 'Lip Liner + Gloss Wand' : 'Lip Liner + Finger Tap',
          shadeName: 'Calibrated Signature Lip',
          shadeHex: hexAt(5, '#9A4858'),
          zoomTarget: ZoomTarget.lip,
          revealRegions: const [MaskRegion.lips, MaskRegion.fullFinal],
          animations: [
            GuideAnimationType.lipPerimeterOutlineTrace,
            GuideAnimationType.lipCenterOmbreTap,
            if (hasGloss) GuideAnimationType.lipGlossCenterPulse,
          ],
          mistake: 'Overlining far above the lip corners, making the mouth droop.',
          fix: 'Stay right inside the natural lip line at the corners and blur center outward.',
          hack: 'Tap lipstick into the center with one finger for a soft-focus blurred edge.',
          productMatchName: hasGloss
              ? 'Creamy Precision Liner & Mirror-Shine Lip Gloss'
              : 'Velvet Sculpt Lip Liner & Cushion Lip Color',
        ),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'lookTitle': lookTitle,
    'steps': steps.map((e) => e.toJson()).toList(),
  };
}

/// Canonical MediaPipe 0..467 face mesh zones (100% compatible with 468 & 478 models).
class MpZones {
  MpZones._();

  static const List<int> faceOval = [
    10, 338, 297, 332, 284, 251, 389, 356, 454, 323, 361, 288, 397, 365, 379,
    378, 400, 377, 152, 148, 176, 149, 150, 136, 172, 58, 132, 93, 234, 127,
    162, 21, 54, 103, 67, 109,
  ];

  static const List<int> underEyeL = [
    33, 7, 163, 144, 145, 153, 154, 155, 133, 114, 121, 120, 119, 118, 117, 111,
  ];
  static const List<int> underEyeR = [
    263, 249, 390, 373, 374, 380, 381, 382, 362, 343, 350, 349, 348, 347, 346, 340,
  ];

  static const List<int> foreheadPerimeter = [103, 67, 109, 10, 338, 297, 332];

  static const List<int> noseBridge = [168, 6, 197, 195, 5, 4];
  static const int noseTip = 4;

  static const List<int> hollowPathL = [234, 137, 147, 213];
  static const List<int> hollowPathR = [454, 366, 376, 433];

  static const List<int> blushL = [
    116, 117, 118, 101, 50, 205, 187, 147, 123, 137, 234, 127,
  ];
  static const List<int> blushPathL = [50, 117, 116, 127];

  static const List<int> blushR = [
    345, 346, 347, 330, 280, 425, 411, 376, 352, 366, 454, 356,
  ];
  static const List<int> blushPathR = [280, 346, 345, 356];

  static const List<int> eyeUpperL = [33, 246, 161, 160, 159, 158, 157, 173, 133];
  static const List<int> eyeLowerL = [33, 7, 163, 144, 145, 153, 154, 155, 133];
  static const int canthusL = 130;

  static const List<int> eyeUpperR = [263, 466, 388, 387, 386, 385, 384, 398, 362];
  static const List<int> eyeLowerR = [263, 249, 390, 373, 374, 380, 381, 382, 362];
  static const int canthusR = 359;

  static const List<int> browLowerL = [46, 53, 52, 65, 55];
  static const List<int> browUpperL = [70, 63, 105, 66, 107];
  static const List<int> browFullL = [70, 63, 105, 66, 107, 55, 65, 52, 53, 46];

  static const List<int> browLowerR = [276, 283, 282, 295, 285];
  static const List<int> browUpperR = [300, 293, 334, 296, 336];
  static const List<int> browFullR = [300, 293, 334, 296, 336, 285, 295, 282, 283, 276];

  static const List<int> lipsOuter = [
    61, 185, 40, 39, 37, 0, 267, 269, 270, 409, 291, 375, 321, 405, 314, 17, 84, 181, 91, 146,
  ];
  static const List<int> cupidsBowPath = [61, 185, 40, 39, 37, 0, 267, 269, 270, 409, 291];

  static const int zoomEyeLandmark = 386;
  static const int zoomLipLandmark = 14;
}

/// Sub-pixel 2D similarity alignment mapping [afterImage] onto [beforeImage]
/// computed from eye centers `(33, 133)` and `(263, 362)`, cancelling out
/// resolution changes or 1–3px crop/scale drift.
class AfterAlignment {
  final Offset beforePivot;
  final Offset afterPivot;
  final double scale;
  final double rotationRad;
  final bool isFallbackAspectFit;

  const AfterAlignment({
    required this.beforePivot,
    required this.afterPivot,
    required this.scale,
    required this.rotationRad,
    this.isFallbackAspectFit = false,
  });

  /// Computes affine/similarity transform from normalized [0..1] landmarks
  /// on both images, or falls back to centered aspect-fit if [afterNorm] is missing.
  factory AfterAlignment.fromNormalizedLandmarks({
    required List<Offset>? beforeNorm,
    required List<Offset>? afterNorm,
    required Size beforeSize,
    required Size afterSize,
  }) {
    if (beforeNorm == null ||
        beforeNorm.length < 468 ||
        afterNorm == null ||
        afterNorm.length < 468) {
      return AfterAlignment.aspectFit(
        srcSize: afterSize,
        dstSize: beforeSize,
      );
    }

    Offset px(List<Offset> norm, Size sz, int idx) =>
        Offset(norm[idx].dx * sz.width, norm[idx].dy * sz.height);

    final bLeft = (px(beforeNorm, beforeSize, 33) + px(beforeNorm, beforeSize, 133)) * 0.5;
    final bRight = (px(beforeNorm, beforeSize, 263) + px(beforeNorm, beforeSize, 362)) * 0.5;
    final aLeft = (px(afterNorm, afterSize, 33) + px(afterNorm, afterSize, 133)) * 0.5;
    final aRight = (px(afterNorm, afterSize, 263) + px(afterNorm, afterSize, 362)) * 0.5;

    final vb = bRight - bLeft;
    final va = aRight - aLeft;
    final distB = vb.distance;
    final distA = va.distance;
    if (distB < 1.0 || distA < 1.0) {
      return AfterAlignment.aspectFit(srcSize: afterSize, dstSize: beforeSize);
    }

    final expectedRatio = math.max(
      beforeSize.width / math.max(1.0, afterSize.width),
      beforeSize.height / math.max(1.0, afterSize.height),
    );
    var scale = distB / distA;
    final relScale = scale / math.max(1e-3, expectedRatio);
    if (relScale < 0.72 || relScale > 1.35) {
      scale = expectedRatio;
    }

    var angle = math.atan2(vb.dy, vb.dx) - math.atan2(va.dy, va.dx);
    while (angle > math.pi) {
      angle -= math.pi * 2;
    }
    while (angle < -math.pi) {
      angle += math.pi * 2;
    }
    // Clamp abnormal angle glitches to protect against extreme outlier frames.
    angle = angle.clamp(-0.28, 0.28);

    return AfterAlignment(
      beforePivot: (bLeft + bRight) * 0.5,
      afterPivot: (aLeft + aRight) * 0.5,
      scale: scale,
      rotationRad: angle,
      isFallbackAspectFit: false,
    );
  }

  /// Safe aspect-fit centered alignment when afterLandmarks cannot be detected.
  factory AfterAlignment.aspectFit({
    required Size srcSize,
    required Size dstSize,
  }) {
    final sx = dstSize.width / math.max(1.0, srcSize.width);
    final sy = dstSize.height / math.max(1.0, srcSize.height);
    final scale = math.max(sx, sy);
    return AfterAlignment(
      beforePivot: Offset(dstSize.width * 0.5, dstSize.height * 0.5),
      afterPivot: Offset(srcSize.width * 0.5, srcSize.height * 0.5),
      scale: scale,
      rotationRad: 0.0,
      isFallbackAspectFit: true,
    );
  }

  /// Transforms a point from [afterImage] pixel coordinates into [beforeImage] pixel space.
  Offset transformPoint(Offset src) {
    final d = src - afterPivot;
    final c = math.cos(rotationRad);
    final s = math.sin(rotationRad);
    return Offset(
      beforePivot.dx + scale * (d.dx * c - d.dy * s),
      beforePivot.dy + scale * (d.dx * s + d.dy * c),
    );
  }

  /// Applies this sub-pixel transform onto [canvas] prior to drawing [afterImage] at origin.
  void applyToCanvas(ui.Canvas canvas) {
    canvas.translate(beforePivot.dx, beforePivot.dy);
    if (rotationRad.abs() > 1e-6) {
      canvas.rotate(rotationRad);
    }
    canvas.scale(scale);
    canvas.translate(-afterPivot.dx, -afterPivot.dy);
  }
}

/// Tilt-aware local eye coordinate frame and landmarks derived exclusively from
/// canonical indices `0..467`.
class EyeGeo {
  final bool isLeftSubject;
  final Offset outerCorner;
  final Offset innerCorner;
  final Offset canthusPt;
  final Offset eyeMid;

  /// Unit vector pointing from [innerCorner] outward toward [outerCorner].
  final Offset eyeOutVec;

  /// Orthogonal unit vector pointing from [eyeMid] toward the brow bone.
  final Offset upVec;

  /// Eye horizontal width (`outerCorner` to `innerCorner` distance).
  final double eyeW;

  /// Exterior lash corner anchor using `130` (left) or `359` (right), ensuring
  /// outer wings never start inside the sclera corner.
  final Offset wingAnchor;

  final List<Offset> upper;
  final List<Offset> lower;
  final List<Offset> browLower;
  final List<Offset> browUpper;
  final List<Offset> browFull;
  final List<Offset> underEye;

  const EyeGeo._({
    required this.isLeftSubject,
    required this.outerCorner,
    required this.innerCorner,
    required this.canthusPt,
    required this.eyeMid,
    required this.eyeOutVec,
    required this.upVec,
    required this.eyeW,
    required this.wingAnchor,
    required this.upper,
    required this.lower,
    required this.browLower,
    required this.browUpper,
    required this.browFull,
    required this.underEye,
  });

  factory EyeGeo.build({
    required bool isLeftSubject,
    required Offset Function(int) pt,
    required List<int> upperIdx,
    required List<int> lowerIdx,
    required int canthusIdx,
    required List<int> browLowerIdx,
    required List<int> browUpperIdx,
    required List<int> browFullIdx,
    required List<int> underEyeIdx,
  }) {
    final upper = upperIdx.map(pt).toList(growable: false);
    final lower = lowerIdx.map(pt).toList(growable: false);
    final browLower = browLowerIdx.map(pt).toList(growable: false);
    final browUpper = browUpperIdx.map(pt).toList(growable: false);
    final browFull = browFullIdx.map(pt).toList(growable: false);
    final underEye = underEyeIdx.map(pt).toList(growable: false);

    final outer = upper.first; // 33 (L) or 263 (R)
    final inner = upper.last; // 133 (L) or 362 (R)
    final eyeMid = (outer + inner) * 0.5;
    final eyeVec = outer - inner;
    final eyeW = math.max(1.0, eyeVec.distance);
    final eyeOutVec = eyeVec / eyeW;

    final rawUp = browLower[2] - eyeMid;
    final proj = eyeOutVec * (rawUp.dx * eyeOutVec.dx + rawUp.dy * eyeOutVec.dy);
    final orthoUp = rawUp - proj;
    final orthoLen = orthoUp.distance;
    // Screen Y grows down; fallback perpendicular if brow & eye degenerate.
    final upVec = orthoLen > 1e-3
        ? orthoUp / orthoLen
        : Offset(-eyeOutVec.dy, eyeOutVec.dx);

    final canthusPt = pt(canthusIdx);
    final canthusOut =
        (canthusPt.dx - outer.dx) * eyeOutVec.dx +
        (canthusPt.dy - outer.dy) * eyeOutVec.dy;
    final outStep = math.max(0.03 * eyeW, 0.11 * eyeW - math.max(0.0, canthusOut));
    final wingAnchor = outer + eyeOutVec * outStep - upVec * (0.015 * eyeW);

    return EyeGeo._(
      isLeftSubject: isLeftSubject,
      outerCorner: outer,
      innerCorner: inner,
      canthusPt: canthusPt,
      eyeMid: eyeMid,
      eyeOutVec: eyeOutVec,
      upVec: upVec,
      eyeW: eyeW,
      wingAnchor: wingAnchor,
      upper: upper,
      lower: lower,
      browLower: browLower,
      browUpper: browUpper,
      browFull: browFull,
      underEye: underEye,
    );
  }

  /// Point in this eye's tilt-aware local frame: `out` along [eyeOutVec], `up` along [upVec].
  Offset local(Offset origin, double outRatio, double upRatio) =>
      origin + eyeOutVec * (outRatio * eyeW) + upVec * (upRatio * eyeW);

  /// Soft lifted outer wing tip (`normalize(eyeOut * 0.92 + up * 0.38) * eyeW * 0.24`).
  Offset get softWingTip {
    final dir = _norm(eyeOutVec * 0.92 + upVec * 0.38);
    return wingAnchor + dir * (eyeW * 0.24);
  }

  /// Lifted Siren outer wing tip (`normalize(eyeOut * 0.88 + up * 0.45) * eyeW * 0.28`).
  Offset get sirenOuterWingTip {
    final dir = _norm(eyeOutVec * 0.88 + upVec * 0.45);
    return wingAnchor + dir * (eyeW * 0.28);
  }

  /// Siren inner corner beak start & tip (`normalize(-eyeOut * 0.86 - up * 0.48) * eyeW * 0.15`).
  Offset get sirenInnerOrigin => innerCorner;
  Offset get sirenInnerTip {
    final dir = _norm(-eyeOutVec * 0.86 - upVec * 0.48);
    return sirenInnerOrigin + dir * (eyeW * 0.15);
  }

  /// Downturned puppy wing tip (`normalize(eyeOut * 0.96 - up * 0.22) * eyeW * 0.20`).
  Offset get puppyWingTip {
    final dir = _norm(eyeOutVec * 0.96 - upVec * 0.22);
    return wingAnchor + dir * (eyeW * 0.20);
  }

  /// Midpoint quadratic-smoothed mobile crease arc above [upper] toward [browLower].
  /// Both [upper] and [browLower] run outer -> inner, so index `k` aligns directly.
  List<Offset> get creaseArcPoints {
    const midIdx = [1, 2, 4, 6, 7];
    final pts = <Offset>[];
    for (var k = 0; k < midIdx.length; k++) {
      final lidPt = upper[midIdx[k]];
      final browPt = browLower[k];
      // Sit ~48% up from upper lash margin toward lower brow edge.
      pts.add(Offset.lerp(lidPt, browPt, 0.48)!);
    }
    return pts;
  }

  /// Full socket polygon covering crease smoke, upper/lower lids, tear duct, and wing room.
  List<Offset> get fullEyeMaskPoly {
    final bStart = local(browLower.first, 0.26, -0.08);
    final b1 = browLower[1] - upVec * (0.04 * eyeW);
    final b2 = browLower[2] - upVec * (0.03 * eyeW);
    final b3 = browLower[3] - upVec * (0.04 * eyeW);
    final bEnd = local(browLower.last, -0.14, -0.10);
    final innerFlare = local(innerCorner, -0.22, -0.04);
    final lowInner = local(lower[6], -0.02, -0.20);
    final lowMid = local(lower[4], 0.0, -0.22);
    final lowOuter = local(lower[2], 0.06, -0.22);
    final wingFlare = wingAnchor + eyeOutVec * (0.38 * eyeW) + upVec * (0.28 * eyeW);
    return [
      bStart,
      b1,
      b2,
      b3,
      bEnd,
      innerFlare,
      lowInner,
      lowMid,
      lowOuter,
      wingFlare,
    ];
  }

  /// Mobile lid, inner tear-duct, tightline, and wing cutout revealed only in [MaskRegion.eyeLidAndLiner].
  List<Offset> get innerLidAndLinerCutout {
    final creasePts = creaseArcPoints;
    final wingPeak = wingAnchor + eyeOutVec * (0.36 * eyeW) + upVec * (0.30 * eyeW);
    final wingBase = wingAnchor + eyeOutVec * (0.34 * eyeW) - upVec * (0.06 * eyeW);
    return [
      local(innerCorner, -0.20, -0.05),
      local(upper[6], 0.0, 0.14),
      Offset.lerp(upper[4], creasePts[2], 0.42)!,
      Offset.lerp(upper[2], creasePts[1], 0.35)!,
      wingPeak,
      wingBase,
      local(lower[2], 0.02, -0.09),
      local(lower[4], 0.0, -0.08),
      local(lower[6], -0.02, -0.08),
    ];
  }
}

/// Complete canvas-space face geometry built from normalized `[0.0, 1.0]` MediaPipe
/// landmarks `0..467` and target [canvasSize].
class FaceGeometry {
  final Size canvasSize;
  final List<Offset> pixels;
  final double faceW;
  final double faceH;
  final Offset noseTipPt;
  final List<Offset> faceOval;
  final List<Offset> foreheadPerimeter;
  final List<Offset> noseBridge;
  final List<Offset> hollowPathL;
  final List<Offset> hollowPathR;
  final List<Offset> blushL;
  final List<Offset> blushR;
  final List<Offset> blushPathL;
  final List<Offset> blushPathR;
  final List<Offset> lipsOuter;
  final List<Offset> cupidsBowPath;
  final EyeGeo leftEye;
  final EyeGeo rightEye;

  const FaceGeometry._({
    required this.canvasSize,
    required this.pixels,
    required this.faceW,
    required this.faceH,
    required this.noseTipPt,
    required this.faceOval,
    required this.foreheadPerimeter,
    required this.noseBridge,
    required this.hollowPathL,
    required this.hollowPathR,
    required this.blushL,
    required this.blushR,
    required this.blushPathL,
    required this.blushPathR,
    required this.lipsOuter,
    required this.cupidsBowPath,
    required this.leftEye,
    required this.rightEye,
  });

  /// Builds [FaceGeometry] from normalized `[0.0, 1.0]` landmarks (length >= 468)
  /// scaled to [canvasSize].
  factory FaceGeometry.fromNormalized({
    required List<Offset> normalizedLandmarks,
    required Size canvasSize,
  }) {
    assert(
      normalizedLandmarks.length >= 468,
      'FaceGeometry requires at least 468 canonical landmarks.',
    );
    final pixels = List<Offset>.generate(
      normalizedLandmarks.length,
      (i) => Offset(
        normalizedLandmarks[i].dx * canvasSize.width,
        normalizedLandmarks[i].dy * canvasSize.height,
      ),
      growable: false,
    );

    Offset pt(int index) => pixels[index.clamp(0, 467)];
    List<Offset> mapIdx(List<int> indices) =>
        indices.map(pt).toList(growable: false);

    final leftCheekEdge = pt(234);
    final rightCheekEdge = pt(454);
    final topHead = pt(10);
    final chin = pt(152);
    final faceW = math.max(20.0, (rightCheekEdge - leftCheekEdge).distance);
    final faceH = math.max(20.0, (chin - topHead).distance);

    return FaceGeometry._(
      canvasSize: canvasSize,
      pixels: pixels,
      faceW: faceW,
      faceH: faceH,
      noseTipPt: pt(MpZones.noseTip),
      faceOval: mapIdx(MpZones.faceOval),
      foreheadPerimeter: mapIdx(MpZones.foreheadPerimeter),
      noseBridge: mapIdx(MpZones.noseBridge),
      hollowPathL: mapIdx(MpZones.hollowPathL),
      hollowPathR: mapIdx(MpZones.hollowPathR),
      blushL: _sortPolygonAroundCentroid(mapIdx(MpZones.blushL)),
      blushR: _sortPolygonAroundCentroid(mapIdx(MpZones.blushR)),
      blushPathL: mapIdx(MpZones.blushPathL),
      blushPathR: mapIdx(MpZones.blushPathR),
      lipsOuter: mapIdx(MpZones.lipsOuter),
      cupidsBowPath: mapIdx(MpZones.cupidsBowPath),
      leftEye: EyeGeo.build(
        isLeftSubject: true,
        pt: pt,
        upperIdx: MpZones.eyeUpperL,
        lowerIdx: MpZones.eyeLowerL,
        canthusIdx: MpZones.canthusL,
        browLowerIdx: MpZones.browLowerL,
        browUpperIdx: MpZones.browUpperL,
        browFullIdx: MpZones.browFullL,
        underEyeIdx: MpZones.underEyeL,
      ),
      rightEye: EyeGeo.build(
        isLeftSubject: false,
        pt: pt,
        upperIdx: MpZones.eyeUpperR,
        lowerIdx: MpZones.eyeLowerR,
        canthusIdx: MpZones.canthusR,
        browLowerIdx: MpZones.browLowerR,
        browUpperIdx: MpZones.browUpperR,
        browFullIdx: MpZones.browFullR,
        underEyeIdx: MpZones.underEyeR,
      ),
    );
  }

  /// Maps a single landmark index `0..467` into [canvasSize] pixel space.
  Offset landmark(int index) => pixels[index.clamp(0, 467)];

  /// Normalized zoom anchor (`0..1`) for [ZoomTarget] framing.
  Offset zoomCenterNormalized(ZoomTarget target) {
    final px = switch (target) {
      ZoomTarget.full => Offset(canvasSize.width * 0.5, canvasSize.height * 0.5),
      ZoomTarget.eye => landmark(MpZones.zoomEyeLandmark),
      ZoomTarget.lip => landmark(MpZones.zoomLipLandmark),
    };
    return Offset(
      (px.dx / math.max(1.0, canvasSize.width)).clamp(0.0, 1.0),
      (px.dy / math.max(1.0, canvasSize.height)).clamp(0.0, 1.0),
    );
  }

  /// Nose bridge + tip nose-kiss blush zone for Igari / Sun-kissed looks.
  List<Offset> get noseKissPatch {
    final tip = noseTipPt;
    final bridgeMid = landmark(195);
    final w = faceW * 0.085;
    final h = faceW * 0.055;
    return [
      Offset(tip.dx - w, tip.dy - h * 0.35),
      Offset(bridgeMid.dx, bridgeMid.dy - h * 0.15),
      Offset(tip.dx + w, tip.dy - h * 0.35),
      Offset(tip.dx + w * 0.75, tip.dy + h * 0.55),
      Offset(tip.dx - w * 0.75, tip.dy + h * 0.55),
    ];
  }

  /// Smooth closed polygon via midpoint quadratic Beziers, radially expanded by [expand]
  /// around its centroid.
  static ui.Path smoothClosedPath(List<Offset> pts, {double expand = 1.0}) {
    final path = ui.Path();
    if (pts.isEmpty) return path;
    if (pts.length == 1) {
      path.addOval(Rect.fromCircle(center: pts.first, radius: 1));
      return path;
    }

    var scaled = pts;
    if ((expand - 1.0).abs() > 1e-4) {
      var cx = 0.0;
      var cy = 0.0;
      for (final p in pts) {
        cx += p.dx;
        cy += p.dy;
      }
      cx /= pts.length;
      cy /= pts.length;
      final center = Offset(cx, cy);
      scaled = [
        for (final p in pts) center + (p - center) * expand,
      ];
    }

    if (scaled.length == 2) {
      path
        ..moveTo(scaled[0].dx, scaled[0].dy)
        ..lineTo(scaled[1].dx, scaled[1].dy)
        ..close();
      return path;
    }

    final n = scaled.length;
    final firstMid = (scaled.last + scaled.first) * 0.5;
    path.moveTo(firstMid.dx, firstMid.dy);
    for (var i = 0; i < n; i++) {
      final pCurr = scaled[i];
      final pNext = scaled[(i + 1) % n];
      final mid = (pCurr + pNext) * 0.5;
      path.quadraticBezierTo(pCurr.dx, pCurr.dy, mid.dx, mid.dy);
    }
    path.close();
    return path;
  }

  /// Smooth open quadratic Bezier spline connecting [pts] via midpoints.
  static ui.Path smoothOpenPath(List<Offset> pts) {
    final path = ui.Path();
    if (pts.isEmpty) return path;
    path.moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) return path;
    if (pts.length == 2) {
      path.lineTo(pts[1].dx, pts[1].dy);
      return path;
    }
    for (var i = 1; i < pts.length - 1; i++) {
      final mid = (pts[i] + pts[i + 1]) * 0.5;
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }
}

Offset _norm(Offset v) {
  final d = v.distance;
  return d > 1e-6 ? v / d : const Offset(1, 0);
}

List<Offset> _sortPolygonAroundCentroid(List<Offset> pts) {
  if (pts.length <= 3) return pts;
  var cx = 0.0;
  var cy = 0.0;
  for (final p in pts) {
    cx += p.dx;
    cy += p.dy;
  }
  cx /= pts.length;
  cy /= pts.length;
  final sorted = List<Offset>.of(pts);
  sorted.sort(
    (a, b) => math.atan2(a.dy - cy, a.dx - cx).compareTo(
      math.atan2(b.dy - cy, b.dx - cx),
    ),
  );
  return sorted;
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
