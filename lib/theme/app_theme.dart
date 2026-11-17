import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Soft cloud greige canvas background for 3D card pop and glowing rims
  static const Color softOffWhite = Color(0xFFEFECE6);
  static const Color delicateOrchid = Color(0xFFF3E8F2);
  static const Color background = softOffWhite;
  static const Color surface = Color(0xFFFFFFFF);

  // Dark plum primary typography
  static const Color textPrimary = Color(0xFF261120);

  // Soft muted dusty mauve/plum for subtitles and hints
  static const Color textSecondary = Color(0xFF8D7484);

  // Matte rose / raspberry pink accent
  static const Color accentPink = Color(0xFFE0537E);

  // Soft blush-pink tints for cards, pills and button backgrounds
  static const Color cardBg = Color(0xFFFDE6F0);
  static const Color cardCreamBg = Color(0xFFF7EFE4);
  static const Color cardCreamPressed = Color(0xFFECE1D3);
  static const Color pillBg = Color(0xFFFBEFF2);
  static const Color pillActiveBg = Color(0xFFE0537E);
  static const Color buttonBg = Color(0xFFFDECEF);

  // Navigation bar
  static const Color navBarBg = Color(0xFFFFFFFF);
  static const Color navSelectedPill = Color(0xFFFDE8EE);
  static const Color navIconUnselected = Color(0xFF261120);
  static const Color navIconSelected = Color(0xFFE0537E);

  // Dashed border color for upload zone
  static const Color dashedBorder = Color(0xFFE0537E);
  static const Color uploadBoxBg = Color(0xFFFFF7F9);

  // Disabled states
  static const Color disabledBg = Color(0xFFFDECEF);
  static const Color disabledText = Color(0xFFDCA8B5);
}

class AppTheme {
  static ThemeData get lightTheme => buildTheme(useGoogleFonts: true);

  static ThemeData buildTheme({bool useGoogleFonts = true}) {
    final base = ThemeData.light();
    final textTheme = useGoogleFonts
        ? GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        : base.textTheme;

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.accentPink,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}
