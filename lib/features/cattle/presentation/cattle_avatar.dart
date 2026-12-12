import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/momow_colors.dart';

/// Displays either the cow's saved local photo or a warm pastel monogram avatar.
class CattleAvatar extends StatelessWidget {
  const CattleAvatar({
    super.key,
    required this.name,
    this.photoPath,
    this.size = 60,
    this.radius = 20,
  });

  final String name;
  final String? photoPath;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final hasFile = photoPath != null &&
        photoPath!.isNotEmpty &&
        File(photoPath!).existsSync();

    if (hasFile) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.file(
          File(photoPath!),
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }

    final initial = name.trim().isEmpty
        ? 'S'
        : name.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: MomowColors.freshLimeSoft,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: MomowColors.freshLime, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w800,
          color: MomowColors.meadowGreen,
        ),
      ),
    );
  }
}
