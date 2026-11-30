import '../models/explore_look_models.dart';

/// Deterministic, hand-choreographed Explore looks with fixed makeup prompts
/// and movement-focused MediaPipe animations (independent of product/shade).
class ExploreLooksCatalog {
  ExploreLooksCatalog._();

  static const ExploreLookSpec toastedCopperCaramelGlam = ExploreLookSpec(
    id: 'toasted_copper_caramel_glam',
    title: 'Toasted Copper & Caramel',
    category: 'Glam',
    coverAsset: 'assets/looks/latte_makeup.png',
    dynamicMakeupBlock: '''
1. COMPLEXION (Sun-Kissed Golden-Satin Base):
- A seamless, natural skin-finish satin foundation that subtly evens out skin tone while keeping natural pores and realistic texture fully visible.
- Diffused, warm-toned contouring just beneath the cheekbones, temples, and jawline using a cream-bronzer logic that melts into the skin for a natural, sun-warmed sculpting.
- A delicate touch of warm, balmy champagne-gold highlighter catches the light subtly on her upper cheekbones and the bridge of her nose.

2. CHEEKS (Spiced Terracotta & Copper "Blonzer" Flush):
- A rich, softly draped wash of warm terracotta, cinnamon, and almond-brown blush (a sun-kissed flush) blended over the apples of the cheeks, sweeping high toward the temples and lightly brushed across the bridge of her nose to mimic a natural, sun-warmed flush.

3. EYES (Toasty Copper & Bronze):
- Soft, matte warm-brown and terracotta shadows through the crease as a diffused transition.
- Deepened outer-V and upper lash line with richly blended toasted bronze, copper, and dark espresso eyeshadow, softly smoked outward for lived-in dimension.
- A delicate, finely-milled metallic copper-bronze catches the light across the center of her eyelids, and the outer corners are subtly deepened with a smoked espresso-brown shadow.
- Dark brown-black eyeliner is smudged lightly along both her upper and lower lash lines for a lived-in, softly defined effect, with a touch of natural mascara.

4. BROWS:
- Fluffy, natural brows groomed and feathered gently upward, filled with fine, hair-like strokes to frame the face softly without harsh edges.

5. LIPS (Caramel & Warm Brown Glaze — Focal Point):
- Prepped with a deep chestnut and spiced-brown lip liner, softly diffused for blurred edges.
- Filled with a warm toasted caramel and cinnamon-brown lipstick.
- A touch of glossy, warm brown lip glaze (like caramelized brown sugar or lip oil) is layered on top, primarily in the center, giving the lips a rich, plush, and hydrated appearance.
''',
    steps: [
      ExploreLookStep(
        stepNumber: 1,
        kicker: 'Foundation',
        title: 'Apply & Blend Foundation',
        movementCue:
            'Dot foundation in the center of your face, then buff outward toward the perimeter.',
        subCues: [
          ExploreMotionCue(
            label: 'Foundation Dots',
            instruction: 'Tap foundation dots on forehead center, inner cheeks, and chin.',
          ),
          ExploreMotionCue(
            label: 'Outward Blend',
            instruction: 'Buff foundation outward toward hairline, ears, and jawline until seamless.',
          ),
        ],
        zoomTarget: ExploreZoomTarget.full,
        revealRegions: [ExploreMaskRegion.foundationBase],
        animations: [ExploreAnimationType.foundationBlend],
      ),
      ExploreLookStep(
        stepNumber: 2,
        kicker: 'Contour & Highlighter',
        title: 'Contour, Bronze & Highlight',
        movementCue:
            'Sweep contour and bronzer around temples, cheek hollows, and jaw, then tap highlighter onto high points.',
        subCues: [
          ExploreMotionCue(
            label: 'Contour & Bronzer',
            instruction: 'Sweep C-arcs around temples and beneath cheekbones toward your ears.',
          ),
          ExploreMotionCue(
            label: 'Jawline Contour',
            instruction: 'Blend contour softly along the lower jawline from chin to ear.',
          ),
          ExploreMotionCue(
            label: 'Highlighter',
            instruction: 'Tap highlighter along upper cheekbones and straight down the nose bridge.',
          ),
        ],
        zoomTarget: ExploreZoomTarget.full,
        revealRegions: [ExploreMaskRegion.contourAndGlow],
        animations: [
          ExploreAnimationType.cheekHollowContourSweep,
          ExploreAnimationType.foreheadTempleBronzeArc,
          ExploreAnimationType.jawlineContourSweep,
          ExploreAnimationType.cheekboneAndNoseHighlight,
        ],
      ),
      ExploreLookStep(
        stepNumber: 3,
        kicker: 'Blush',
        title: 'Apply & Drape Blush',
        movementCue:
            'Tap blush onto cheek apples, drape upward toward temples, and brush across the nose bridge.',
        subCues: [
          ExploreMotionCue(
            label: 'Cheek Blush',
            instruction: 'Tap blush on cheek apples, then sweep upward into the temples.',
          ),
          ExploreMotionCue(
            label: 'Nose Bridge Blush',
            instruction: 'Brush remaining blush horizontally across the nose bridge to connect both cheeks.',
          ),
        ],
        zoomTarget: ExploreZoomTarget.full,
        revealRegions: [ExploreMaskRegion.cheeksBlush],
        animations: [
          ExploreAnimationType.blushAppleToTempleDrape,
          ExploreAnimationType.blushNoseBridgeKiss,
        ],
      ),
      ExploreLookStep(
        stepNumber: 4,
        kicker: 'Eyeshadow',
        title: 'Crease, Outer-V & Lower Lash',
        movementCue:
            'Sweep transition eyeshadow in the crease, tap outer-V shadow, and smudge the lower lash line.',
        subCues: [
          ExploreMotionCue(
            label: 'Crease Eyeshadow',
            instruction: 'Sweep eyeshadow back and forth along your natural eyelid fold.',
          ),
          ExploreMotionCue(
            label: 'Outer-V & Lower Lash',
            instruction: 'Tap deeper eyeshadow into the outer corner and smudge the outer two-thirds below.',
          ),
        ],
        zoomTarget: ExploreZoomTarget.eye,
        revealRegions: [ExploreMaskRegion.eyeCreaseSmoke],
        animations: [
          ExploreAnimationType.creaseWindshieldWiper,
          ExploreAnimationType.outerVSmokeTap,
          ExploreAnimationType.lowerLashSmudge,
        ],
      ),
      ExploreLookStep(
        stepNumber: 5,
        kicker: 'Lid, Eyeliner & Mascara',
        title: 'Lid Shimmer, Liner & Mascara',
        movementCue:
            'Press shimmer eyeshadow onto center lid, smudge upper eyeliner, and curl lashes with mascara.',
        subCues: [
          ExploreMotionCue(
            label: 'Center Lid Shadow',
            instruction: 'Press shimmer eyeshadow onto the middle of the mobile lid (skip inner corner).',
          ),
          ExploreMotionCue(
            label: 'Eyeliner & Mascara',
            instruction: 'Smudge eyeliner along upper lashes with a soft outer smoke, then sweep mascara up.',
          ),
        ],
        zoomTarget: ExploreZoomTarget.eye,
        revealRegions: [ExploreMaskRegion.eyeLidAndLiner],
        animations: [
          ExploreAnimationType.centerLidTap,
          ExploreAnimationType.smudgedUpperLashLiner,
          ExploreAnimationType.naturalLashLift,
        ],
      ),
      ExploreLookStep(
        stepNumber: 6,
        kicker: 'Brows',
        title: 'Groom & Feather Brows',
        movementCue:
            'Brush brows upward with brow gel and add light hair-like brow pencil strokes without sharp edges.',
        subCues: [
          ExploreMotionCue(
            label: 'Brow Gel & Pencil',
            instruction: 'Flick upward strokes from the lower brow edge to the top to feather and fill softly.',
          ),
        ],
        zoomTarget: ExploreZoomTarget.eye,
        revealRegions: [ExploreMaskRegion.brows],
        animations: [ExploreAnimationType.browFeatherUpArrows],
      ),
      ExploreLookStep(
        stepNumber: 7,
        kicker: 'Lips',
        title: 'Lip Liner, Lipstick & Gloss',
        movementCue:
            'Trace and blur lip liner inward, tap lipstick across both lips, and press lip gloss on the center.',
        subCues: [
          ExploreMotionCue(
            label: 'Lip Liner',
            instruction: 'Trace the lip border with lip liner and feather slightly inward for soft edges.',
          ),
          ExploreMotionCue(
            label: 'Lipstick & Lip Gloss',
            instruction: 'Tap lipstick evenly over both lips, then press lip gloss on the lower-lip center.',
          ),
        ],
        zoomTarget: ExploreZoomTarget.lip,
        revealRegions: [ExploreMaskRegion.lips, ExploreMaskRegion.fullFinal],
        animations: [
          ExploreAnimationType.lipPerimeterTraceWithBlur,
          ExploreAnimationType.lipBodyFillTaps,
          ExploreAnimationType.lipCenterGlazePulse,
        ],
      ),
    ],
  );

  static const List<ExploreLookSpec> allLooks = [
    toastedCopperCaramelGlam,
  ];
}
