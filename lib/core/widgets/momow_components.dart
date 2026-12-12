import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/momow_colors.dart';
import 'momo_mascot.dart';

/// Semantic health status tone (always displayed alongside an icon + label).
enum StatusTone { normal, attention, concern, info }

/// Trigger gentle haptic feedback for tactile consumer polish.
abstract final class HapticTap {
  static void light() => HapticFeedback.lightImpact();
  static void medium() => HapticFeedback.mediumImpact();
  static void selection() => HapticFeedback.selectionClick();
}

/// Rounded pastel-friendly container with 24px corner radius by default.
class MomowCard extends StatelessWidget {
  const MomowCard({
    super.key,
    required this.child,
    this.color = MomowColors.creamCard,
    this.borderColor = MomowColors.outlineSoft,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.onTap,
  });

  final Widget child;
  final Color color;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: borderColor != null
          ? BorderSide(color: borderColor!, width: 1.2)
          : BorderSide.none,
    );

    return Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: () {
                HapticTap.light();
                onTap!();
              },
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// Primary large farmer-friendly action button (minimum 54dp height).
class MomowPrimaryButton extends StatelessWidget {
  const MomowPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor = MomowColors.meadowGreen,
    this.foregroundColor = Colors.white,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: (onPressed == null || isLoading)
            ? null
            : () {
                HapticTap.medium();
                onPressed!();
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          disabledBackgroundColor: MomowColors.outlineSoft,
          disabledForegroundColor: MomowColors.secondaryText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: foregroundColor,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 22),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Secondary pastel/outlined action button (minimum 52dp height).
class MomowSecondaryButton extends StatelessWidget {
  const MomowSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor = Colors.white,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed == null
            ? null
            : () {
                HapticTap.light();
                onPressed!();
              },
        style: OutlinedButton.styleFrom(
          backgroundColor: backgroundColor,
          side: const BorderSide(color: MomowColors.outlineSoft, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: MomowColors.darkForest),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Accessible semantic status pill — ALWAYS pairs an icon with readable text.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.compact = false,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg, IconData defaultIcon) = switch (tone) {
      StatusTone.normal => (
          MomowColors.normalGreen,
          MomowColors.normalGreenBg,
          Icons.check_circle_rounded,
        ),
      StatusTone.attention => (
          MomowColors.attentionAmber,
          MomowColors.attentionAmberBg,
          Icons.replay_circle_filled_rounded,
        ),
      StatusTone.concern => (
          MomowColors.concernCoral,
          MomowColors.concernCoralBg,
          Icons.health_and_safety_rounded,
        ),
      StatusTone.info => (
          MomowColors.infoBlue,
          MomowColors.infoBlueBg,
          Icons.info_rounded,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? defaultIcon, size: compact ? 16 : 18, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    fontSize: compact ? 12 : 13,
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean section heading with optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

/// Warm mascot empty state for lists without data.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.title,
    required this.message,
    this.expression = MomoExpression.encouraging,
    this.actionLabel,
    this.onAction,
    this.backgroundColor = MomowColors.freshLimeSoft,
  });

  final String title;
  final String message;
  final MomoExpression expression;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return MomowCard(
      color: backgroundColor,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MomoMascot(expression: expression, size: 120),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: MomowColors.darkForest.withValues(alpha: 0.8),
                ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            MomowPrimaryButton(
              label: actionLabel!,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

/// Reusable confirmation dialog for destructive actions (delete cow/history/reset).
Future<bool> showConfirmActionDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Ya, Hapus',
  String cancelLabel = 'Batal',
  bool isDestructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: Theme.of(ctx).textTheme.titleLarge),
      content: Text(message, style: Theme.of(ctx).textTheme.bodyLarge),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(cancelLabel),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  HapticTap.medium();
                  Navigator.of(ctx).pop(true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDestructive
                      ? MomowColors.concernCoral
                      : MomowColors.meadowGreen,
                  foregroundColor: Colors.white,
                ),
                child: Text(confirmLabel),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return result ?? false;
}
