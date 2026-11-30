import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';

import '../../../models/selfie_calibration.dart';
import '../models/glam_routine_models.dart';

enum ProductPackagingType {
  bottle,
  compact,
  wand,
  palette,
  pencil,
  lipstick,
  pot;

  static ProductPackagingType parse(String? raw, {String? tool, String? name}) {
    final norm = raw?.trim().toLowerCase() ?? '';
    for (final v in ProductPackagingType.values) {
      if (v.name == norm) return v;
    }
    final hint = '${tool ?? ''} ${name ?? ''}'.toLowerCase();
    if (hint.contains('palette') || hint.contains('quad') || hint.contains('shadow')) {
      return ProductPackagingType.palette;
    }
    if (hint.contains('pencil') || hint.contains('liner') || hint.contains('brow')) {
      return ProductPackagingType.pencil;
    }
    if (hint.contains('gloss') || hint.contains('wand') || hint.contains('concealer') || hint.contains('liquid')) {
      return ProductPackagingType.wand;
    }
    if (hint.contains('lip')) return ProductPackagingType.lipstick;
    if (hint.contains('compact') || hint.contains('powder') || hint.contains('blush')) {
      return ProductPackagingType.compact;
    }
    if (hint.contains('balm') || hint.contains('cream') || hint.contains('gel')) {
      return ProductPackagingType.pot;
    }
    return ProductPackagingType.bottle;
  }
}

/// A single Google-Search-grounded, Tier-1 retail cosmetic recommendation
/// calibrated to the user's [SelfieCalibration] and current tutorial step.
class StepProductMatch {
  final String tier;
  final String brand;
  final String productName;
  final String shadeRecommendation;
  final String shadeHex;
  final String finish;
  final String priceEstimate;
  final String retailerHint;
  final String whyItFitsHer;
  final ProductPackagingType packaging;
  final bool isGrounded;

  const StepProductMatch({
    required this.tier,
    required this.brand,
    required this.productName,
    required this.shadeRecommendation,
    required this.shadeHex,
    required this.finish,
    required this.priceEstimate,
    this.retailerHint = 'Sephora / Ulta',
    required this.whyItFitsHer,
    required this.packaging,
    this.isGrounded = false,
  });

  Color get shadeColor {
    final clean = shadeHex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final v = int.tryParse('FF$clean', radix: 16);
      if (v != null) return Color(v);
    }
    return const Color(0xFFD86E87);
  }

  factory StepProductMatch.fromJson(
    Map<String, dynamic> json, {
    required int index,
    required GlamRoutineStep step,
    bool isGrounded = false,
  }) {
    const defaultTiers = ['Hero Match', 'Cult Favorite', 'Budget Dupe'];
    final brand = _str(json['brand'], 'ReGlam Edit');
    final productName = _str(json['productName'], step.productMatchName);
    return StepProductMatch(
      tier: _str(json['tier'], defaultTiers[index.clamp(0, 2)]),
      brand: brand,
      productName: productName,
      shadeRecommendation: _str(json['shadeRecommendation'], step.shadeName),
      shadeHex: _normHex(json['shadeHex']?.toString(), step.shadeHex),
      finish: _str(json['finish'], 'Satin Blend'),
      priceEstimate: _str(json['priceEstimate'], index == 2 ? r'$10' : r'$28'),
      retailerHint: _str(
        json['retailer'] ?? json['retailerHint'],
        index == 2 ? 'Ulta / Target' : 'Sephora',
      ),
      whyItFitsHer: _str(
        json['whyItFitsHer'],
        'Calibrated to flatter your undertone and match ${step.shadeName} seamlessly.',
      ),
      packaging: ProductPackagingType.parse(
        json['packaging']?.toString(),
        tool: step.tool,
        name: productName,
      ),
      isGrounded: (json['isGrounded'] as bool?) ?? isGrounded,
    );
  }

  Map<String, dynamic> toJson() => {
    'tier': tier,
    'brand': brand,
    'productName': productName,
    'shadeRecommendation': shadeRecommendation,
    'shadeHex': shadeHex,
    'finish': finish,
    'priceEstimate': priceEstimate,
    'retailer': retailerHint,
    'whyItFitsHer': whyItFitsHer,
    'packaging': packaging.name,
    'isGrounded': isGrounded,
  };
}

/// Generates 3 Google-Search-grounded, Tier-1 beauty recommendations
/// (US/UK/CA/AU Sephora, Ulta, Nordstrom, Boots, Target) calibrated to a
/// specific tutorial step and [SelfieCalibration].
class ProductMatchService {
  static const String defaultModel = 'gemini-4-hydrogen';

  static const String _systemPrompt = r'''
You are a senior beauty buyer curating currently stocked products for Tier-1 audiences (US, UK, Canada, Australia — sold at Sephora, Ulta, Nordstrom, Boots, Cult Beauty, or Target).

Use Google Search to verify each product name, exact shade name, current USD retail price, and retailer availability before responding.

Return ONLY valid JSON (no markdown commentary outside JSON) matching this schema:
{
  "products": [
    {
      "tier": "Hero Match | Cult Favorite | Budget Dupe",
      "brand": "Real Tier-1 beauty brand",
      "productName": "Exact currently stocked product line name",
      "shadeRecommendation": "Verified real shade name suited to her depth & undertone",
      "shadeHex": "#RRGGBB",
      "finish": "2-3 word finish",
      "priceEstimate": "$XX",
      "retailer": "Sephora | Ulta | Nordstrom | Target | Boots",
      "whyItFitsHer": "1 crisp sentence explaining why this shade & formula works for her skin/features.",
      "packaging": "bottle | compact | wand | palette | pencil | lipstick | pot"
    }
  ]
}

Rules:
- Return exactly 3 verified products:
  1. Hero Match: Prestige Tier-1 pick (e.g. Charlotte Tilbury, Dior, Hourglass, Armani, NARS, Haus Labs, Patrick Ta, YSL).
  2. Cult Favorite: Viral Sephora/TikTok hit (e.g. Rare Beauty, Fenty Beauty, Rhode, Summer Fridays, Glossier, Merit, Tower 28, Kosas, Saie, MAC).
  3. Budget Dupe: Accessible drugstore hero (e.g. e.l.f., NYX, Maybelline, L'Oreal, Milani, ColourPop) under $16.
- Match her skin depth, undertone, and skin type strictly (never suggest chalky or wrong-undertone shades).
- Keep `whyItFitsHer` under 18 words.
''';

  static List<StepProductMatch> parseOrFallback(
    String rawText, {
    required GlamRoutineStep step,
    SelfieCalibration? calibration,
    bool isGrounded = false,
  }) {
    final jsonStr = _extractJson(rawText);
    if (jsonStr != null) {
      try {
        final decoded = jsonDecode(jsonStr);
        if (decoded is Map<String, dynamic> && decoded['products'] is List) {
          final list = (decoded['products'] as List)
              .whereType<Map<String, dynamic>>()
              .take(3)
              .toList();
          if (list.isNotEmpty) {
            return [
              for (var i = 0; i < list.length; i++)
                StepProductMatch.fromJson(
                  list[i],
                  index: i,
                  step: step,
                  isGrounded: isGrounded,
                ),
            ];
          }
        }
      } catch (e) {
        debugPrint('ProductMatchService parse error: $e');
      }
    }
    return fallbackForStep(step: step, calibration: calibration);
  }

  static List<StepProductMatch> fallbackForStep({
    required GlamRoutineStep step,
    SelfieCalibration? calibration,
  }) {
    final skinNote = calibration != null
        ? '${calibration.skinDepth} ${calibration.undertone} skin'
        : 'your complexion';
    final pkg = ProductPackagingType.parse(
      null,
      tool: step.tool,
      name: step.productMatchName,
    );
    return [
      StepProductMatch(
        tier: 'Hero Match',
        brand: 'Sephora Prestige',
        productName: step.productMatchName,
        shadeRecommendation: step.shadeName,
        shadeHex: step.shadeHex,
        finish: 'Skin-First Satin',
        priceEstimate: r'$32',
        retailerHint: 'Sephora',
        whyItFitsHer: 'Balanced pigment tailored for $skinNote.',
        packaging: pkg,
      ),
      StepProductMatch(
        tier: 'Cult Favorite',
        brand: 'Sephora Viral Pick',
        productName: 'Soft-Blend ${step.title}',
        shadeRecommendation: '${step.shadeName} Match',
        shadeHex: step.shadeHex,
        finish: 'Buildable Velvet',
        priceEstimate: r'$24',
        retailerHint: 'Sephora / Ulta',
        whyItFitsHer: 'Melts cleanly with ${step.tool.toLowerCase()} without patchiness.',
        packaging: pkg,
      ),
      StepProductMatch(
        tier: 'Budget Dupe',
        brand: 'Drugstore Hero',
        productName: 'Everyday ${step.productMatchName}',
        shadeRecommendation: step.shadeName,
        shadeHex: step.shadeHex,
        finish: 'Smooth Blend',
        priceEstimate: r'$10',
        retailerHint: 'Ulta / Target',
        whyItFitsHer: 'High-payoff dupe matching ${step.shadeHex} for $skinNote.',
        packaging: pkg,
      ),
    ];
  }

  Future<List<StepProductMatch>> fetchMatches({
    required GlamRoutineStep step,
    required String lookTitle,
    SelfieCalibration? calibration,
  }) async {
    final prompt = _buildPrompt(
      step: step,
      lookTitle: lookTitle,
      calibration: calibration,
    );

    // 1. Primary path: Live Google Search grounding for Tier-1 retail accuracy.
    try {
      final groundedModel = FirebaseAI.agentPlatform().generativeModel(
        model: defaultModel,
        tools: [Tool.googleSearch()],
        generationConfig: GenerationConfig(
          thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.low),
        ),
      );
      final response = await groundedModel.generateContent([Content.text(prompt)]);
      final grounding = response.candidates.firstOrNull?.groundingMetadata;
      final hasChunks = (grounding?.groundingChunks.isNotEmpty ?? false) ||
          (grounding?.webSearchQueries.isNotEmpty ?? false);
      final parsed = parseOrFallback(
        response.text?.trim() ?? '',
        step: step,
        calibration: calibration,
        isGrounded: hasChunks,
      );
      return parsed;
    } catch (e) {
      debugPrint('ProductMatchService Google Search grounding fallback: $e');
    }

    // 2. Secondary path: Standard JSON generation without search tool.
    try {
      final model = FirebaseAI.agentPlatform().generativeModel(
        model: defaultModel,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.low),
        ),
      );
      final response = await model.generateContent([Content.text(prompt)]);
      return parseOrFallback(
        response.text?.trim() ?? '',
        step: step,
        calibration: calibration,
      );
    } catch (e) {
      debugPrint('ProductMatchService static fallback used: $e');
      return fallbackForStep(step: step, calibration: calibration);
    }
  }

  String _buildPrompt({
    required GlamRoutineStep step,
    required String lookTitle,
    SelfieCalibration? calibration,
  }) {
    final userBlock = calibration != null
        ? '''
USER PROFILE:
- Skin Depth: ${calibration.skinDepth}
- Undertone: ${calibration.undertone}
- Skin Type: ${calibration.skinType}
- Eye Shape: ${calibration.eyeShape}
- Brow Color: ${calibration.browColor}
'''
        : '';

    return '''
$_systemPrompt

$userBlock
LOOK: $lookTitle
STEP: ${step.kicker} — ${step.title}
INSTRUCTION: ${step.action}
TOOL: ${step.tool}
CALIBRATED SHADE: ${step.shadeName} (${step.shadeHex})
GENERIC MATCH: ${step.productMatchName}
''';
  }

  static String? _extractJson(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('```')) {
      trimmed = trimmed
          .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    final s = trimmed.indexOf('{');
    final e = trimmed.lastIndexOf('}');
    if (s < 0 || e <= s) return null;
    return trimmed.substring(s, e + 1);
  }
}

String _str(dynamic v, String fb) {
  final s = v?.toString().trim() ?? '';
  return s.isEmpty ? fb : s;
}

String _normHex(String? raw, String fb) {
  if (raw == null) return fb;
  final m = RegExp(r'#?([0-9a-fA-F]{6})').firstMatch(raw.trim());
  return m == null ? fb : '#${m.group(1)!.toUpperCase()}';
}
