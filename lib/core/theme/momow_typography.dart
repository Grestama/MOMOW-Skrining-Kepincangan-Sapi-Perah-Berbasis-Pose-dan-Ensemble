import 'package:flutter/material.dart';

import 'momow_colors.dart';

/// Expressive, high-contrast typography using bundled Plus Jakarta Sans.
abstract final class MomowTypography {
  static const String fontFamily = 'PlusJakartaSans';

  static TextTheme get textTheme => const TextTheme(
        displaySmall: TextStyle(
          fontFamily: fontFamily,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          height: 1.2,
          letterSpacing: -0.4,
          color: MomowColors.darkForest,
        ),
        headlineMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 24,
          fontWeight: FontWeight.w800,
          height: 1.25,
          letterSpacing: -0.3,
          color: MomowColors.darkForest,
        ),
        headlineSmall: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 1.3,
          color: MomowColors.darkForest,
        ),
        titleLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          height: 1.35,
          color: MomowColors.darkForest,
        ),
        titleMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          height: 1.4,
          color: MomowColors.darkForest,
        ),
        bodyLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w500,
          height: 1.5,
          color: MomowColors.darkForest,
        ),
        bodyMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          height: 1.5,
          color: MomowColors.secondaryText,
        ),
        labelLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          height: 1.2,
          color: MomowColors.darkForest,
        ),
        labelMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          height: 1.25,
          color: MomowColors.secondaryText,
        ),
      );
}
