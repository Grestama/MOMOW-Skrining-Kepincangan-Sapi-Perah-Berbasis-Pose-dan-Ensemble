import 'package:flutter/material.dart';

import 'momow_colors.dart';
import 'momow_typography.dart';

/// Material 3 theme heavily customized for MOMOW's farmer-friendly identity.
abstract final class MomowTheme {
  static ThemeData get light {
    final textTheme = MomowTypography.textTheme;
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: MomowColors.meadowGreen,
      onPrimary: Colors.white,
      primaryContainer: MomowColors.freshLime,
      onPrimaryContainer: MomowColors.darkForest,
      secondary: MomowColors.sunnyYellow,
      onSecondary: MomowColors.darkForest,
      secondaryContainer: MomowColors.skyBlueSoft,
      onSecondaryContainer: MomowColors.darkForest,
      tertiary: MomowColors.softPeach,
      onTertiary: MomowColors.darkForest,
      error: MomowColors.concernCoral,
      onError: Colors.white,
      errorContainer: MomowColors.concernCoralBg,
      onErrorContainer: MomowColors.concernCoral,
      surface: MomowColors.milkWhite,
      onSurface: MomowColors.darkForest,
      surfaceContainerHighest: MomowColors.softWarmGrey,
      onSurfaceVariant: MomowColors.secondaryText,
      outline: MomowColors.outlineSoft,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: MomowTypography.fontFamily,
      scaffoldBackgroundColor: MomowColors.milkWhite,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: MomowColors.milkWhite,
        foregroundColor: MomowColors.darkForest,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
        iconTheme: const IconThemeData(color: MomowColors.darkForest, size: 24),
      ),
      cardTheme: CardThemeData(
        color: MomowColors.creamCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: MomowColors.outlineSoft, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MomowColors.meadowGreen,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 54),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(
            fontFamily: MomowTypography.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: MomowColors.darkForest,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: MomowColors.outlineSoft, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(
            fontFamily: MomowTypography.fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: MomowColors.meadowGreen,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: MomowTypography.fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: MomowColors.outlineSoft, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: MomowColors.outlineSoft, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: MomowColors.meadowGreen, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: MomowColors.concernCoral, width: 1.6),
        ),
        hintStyle: textTheme.bodyMedium,
        labelStyle: textTheme.bodyMedium?.copyWith(color: MomowColors.darkForest),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: MomowColors.softWarmGrey,
        selectedColor: MomowColors.freshLime,
        labelStyle: const TextStyle(
          fontFamily: MomowTypography.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: MomowColors.darkForest,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Colors.transparent),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: MomowColors.darkForest,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: MomowColors.milkWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
    );
  }
}
