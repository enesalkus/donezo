import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../providers/healing_provider.dart';
import 'sos_button.dart';

/// Displays a modal dialog over a dimmed backdrop while keeping the floating
/// [SosButton] elevated, bright, and tappable at the exact bottom-center
/// coordinates of [HomeScreen].
Future<T?> showSosOverlayDialog<T>({
  required BuildContext context,
  required WidgetBuilder dialogBuilder,
  required VoidCallback onSosPressed,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 72),
              child: dialogBuilder(dialogContext),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(
                  bottom: kFloatingActionButtonMargin,
                ),
                child: SizedBox(
                  height: 56,
                  child: Center(
                    child: SosButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        onSosPressed();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
        ),
        child: child,
      );
    },
  );
}

/// Interactive MindSafe card displaying Healing Mode status, weekly photo quota
/// progress, setup flow, quota reset, and compassionate pause confirmation.
class HealingModeCard extends StatelessWidget {
  final HealingProvider healingProvider;
  final VoidCallback onOpenCalmingCenter;

  const HealingModeCard({
    super.key,
    required this.healingProvider,
    required this.onOpenCalmingCenter,
  });

  void _showSetupDialog(BuildContext context) {
    int selectedQuota = 7;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final secondaryText = isDark
            ? AppConstants.darkTextSecondary
            : AppConstants.lightTextSecondary;
        final primaryAccent =
            isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Row(
                children: [
                  Icon(Icons.spa_rounded, color: primaryAccent, size: 24),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('Start Healing Mode')),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose your starting weekly photo quota. Each week, your quota gently steps down by 1 photo to help build confidence in your memory.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: secondaryText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppConstants.darkSurfaceSecondary
                              : AppConstants.pastelTeal,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '$selectedQuota photos / week',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: primaryAccent,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Decrease quota',
                          onPressed: selectedQuota > 3
                              ? () => setState(() => selectedQuota--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                        ),
                        Expanded(
                          child: Slider(
                            value: selectedQuota.toDouble(),
                            min: 3,
                            max: 15,
                            divisions: 12,
                            label: '$selectedQuota',
                            onChanged: (value) {
                              setState(() => selectedQuota = value.round());
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: 'Increase quota',
                          onPressed: selectedQuota < 15
                              ? () => setState(() => selectedQuota++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    healingProvider.enableHealingMode(selectedQuota);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Healing Mode started with $selectedQuota photos for Week 1.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                  },
                  child: const Text('Start Healing Mode'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showResetQuotaDialog(BuildContext context) {
    showSosOverlayDialog<void>(
      context: context,
      onSosPressed: onOpenCalmingCenter,
      dialogBuilder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final accent =
            isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.refresh_rounded, color: accent, size: 24),
              const SizedBox(width: 8),
              const Expanded(child: Text('Reset Weekly Quota?')),
            ],
          ),
          content: Text(
            'This will reset your photo count for Week ${healingProvider.weekNumber} back to ${healingProvider.currentQuota}. If anxiety feels high right now, consider taking a calm breath in the Calming Center first.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                healingProvider.resetCurrentQuota();
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Weekly photo quota has been reset.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  void _showPauseDialog(BuildContext context) {
    showSosOverlayDialog<void>(
      context: context,
      onSosPressed: onOpenCalmingCenter,
      dialogBuilder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final accent =
            isDark ? AppConstants.accentMint : AppConstants.sereneGreen;

        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.spa_rounded, color: accent, size: 24),
              const SizedBox(width: 8),
              const Expanded(child: Text('Pause Healing Mode?')),
            ],
          ),
          content: Text(
            "You've already come this far—you don't need photos to trust yourself. If anxiety feels overwhelming right now, take a moment in the Calming Center instead.",
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                healingProvider.disableHealingMode();
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Healing Mode paused. You can restart anytime.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
              },
              child: const Text('Turn Off Anyway'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Keep Active'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isActive = healingProvider.isEnabled;

    final containerColor = isActive
        ? (isDark
            ? AppConstants.darkCompletedCard
            : AppConstants.lightCompletedCard)
        : (isDark ? AppConstants.darkSurface : AppConstants.lightSurface);

    final borderColor = isActive
        ? (isDark
            ? AppConstants.accentMint.withValues(alpha: 0.7)
            : AppConstants.softSage)
        : (isDark ? AppConstants.darkBorder : AppConstants.lightBorder);

    final statusColor =
        isDark ? AppConstants.accentMint : AppConstants.sereneGreen;

    final primaryTextColor =
        isDark ? AppConstants.darkTextPrimary : AppConstants.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: isActive
              ? () => _showPauseDialog(context)
              : () => _showSetupDialog(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: isActive
                ? _buildActiveContent(
                    context: context,
                    theme: theme,
                    isDark: isDark,
                    statusColor: statusColor,
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                  )
                : _buildInactiveContent(
                    theme: theme,
                    isDark: isDark,
                    primaryTextColor: primaryTextColor,
                    secondaryTextColor: secondaryTextColor,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildInactiveContent({
    required ThemeData theme,
    required bool isDark,
    required Color primaryTextColor,
    required Color secondaryTextColor,
  }) {
    final accent = isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isDark
                ? AppConstants.accentMint.withValues(alpha: 0.16)
                : AppConstants.pastelTeal,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.spa_rounded,
            size: 22,
            color: accent,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Healing Mode',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: primaryTextColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Ready to trust your memory? Gradually reduce photo-checking habits at your own pace.',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  height: 1.35,
                  color: secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Icon(
          Icons.chevron_right_rounded,
          color: secondaryTextColor,
        ),
      ],
    );
  }

  Widget _buildActiveContent({
    required BuildContext context,
    required ThemeData theme,
    required bool isDark,
    required Color statusColor,
    required Color primaryTextColor,
    required Color secondaryTextColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.spa_rounded,
                      size: 16,
                      color: statusColor,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Healing Mode Active',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                foregroundColor:
                    isDark ? AppConstants.accentMint : AppConstants.primaryTeal,
              ),
              onPressed: () => _showResetQuotaDialog(context),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text(
                'Reset Quota',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Week ${healingProvider.weekNumber} • ${healingProvider.remainingPhotos} / ${healingProvider.currentQuota} photos left',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: primaryTextColor,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: healingProvider.remainingProgress,
            minHeight: 7,
            backgroundColor: isDark
                ? AppConstants.darkSurfaceSecondary
                : AppConstants.lightSurfaceSecondary,
            valueColor: AlwaysStoppedAnimation<Color>(statusColor),
          ),
        ),
      ],
    );
  }
}
