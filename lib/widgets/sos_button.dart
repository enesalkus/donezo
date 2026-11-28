import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// Reusable emergency/calming support button for immediate access to SOS tools.
/// Styled with a soft, accessible coral-rose accent that harmonizes with the
/// MindSafe Light and Dark themes without feeling harsh or anxiety-inducing.
class SosButton extends StatelessWidget {
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;
  final String label;
  final String tooltip;

  const SosButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.label = 'SOS',
    this.tooltip = 'SOS Calming Support',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final backgroundColor = isDark
        ? AppConstants.sosDarkBackground
        : AppConstants.sosLightBackground;
    final foregroundColor = isDark
        ? AppConstants.sosDarkForeground
        : AppConstants.sosLightForeground;
    final borderColor =
        isDark ? AppConstants.sosDarkBorder : AppConstants.sosLightBorder;

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: backgroundColor.withValues(alpha: isDark ? 0.32 : 0.28),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: backgroundColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
              side: BorderSide(
                color: borderColor.withValues(alpha: isDark ? 0.45 : 0.35),
                width: 1.2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              onLongPress: onLongPress,
              splashColor: foregroundColor.withValues(alpha: 0.16),
              highlightColor: foregroundColor.withValues(alpha: 0.08),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 50,
                  minWidth: 96,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.health_and_safety_rounded,
                        size: 20,
                        color: foregroundColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: foregroundColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
