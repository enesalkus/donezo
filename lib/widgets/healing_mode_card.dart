import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../providers/healing_provider.dart';
import 'sos_button.dart';

/// Displays a modal dialog over a dimmed backdrop while keeping an enlarged,
/// animated [SosButton] elevated, bright, and tappable at the bottom-center
/// of the screen.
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
              padding: const EdgeInsets.only(bottom: 84),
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
                    child: _ElevatedOverlaySosButton(
                      onActivated: () {
                        Navigator.of(dialogContext)
                            .popUntil((route) => route is! PopupRoute);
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

/// Foreground SOS button rendered at an elevated `1.18x` scale above dimmed
/// dialogs with a smooth press scale-down/scale-up animation before navigating.
class _ElevatedOverlaySosButton extends StatefulWidget {
  final VoidCallback onActivated;

  const _ElevatedOverlaySosButton({required this.onActivated});

  @override
  State<_ElevatedOverlaySosButton> createState() =>
      _ElevatedOverlaySosButtonState();
}

class _ElevatedOverlaySosButtonState extends State<_ElevatedOverlaySosButton> {
  static const double _restingScale = 1.18;
  static const double _pressedScale = 1.06;
  static const double _releaseScale = 1.24;

  double _scale = _restingScale;
  bool _isAnimating = false;

  Future<void> _handlePressed() async {
    if (_isAnimating) return;
    setState(() {
      _isAnimating = true;
      _scale = _pressedScale;
    });

    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (!mounted) return;

    setState(() {
      _scale = _releaseScale;
    });

    await Future<void>.delayed(const Duration(milliseconds: 110));
    if (!mounted) return;

    widget.onActivated();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _scale,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeInOut,
      child: SosButton(
        onPressed: _handlePressed,
      ),
    );
  }
}

/// Interactive MindSafe card displaying Healing Mode status, daily photo quota
/// progress, weekly step-down setup, two-step confirmation dialogs, and
/// foreground SOS support.
class HealingModeCard extends StatelessWidget {
  final HealingProvider healingProvider;
  final VoidCallback onOpenCalmingCenter;

  const HealingModeCard({
    super.key,
    required this.healingProvider,
    required this.onOpenCalmingCenter,
  });

  void _showSetupDialog(BuildContext context) {
    int selectedDailyQuota = 5;
    int selectedWeeklyDecrement = 1;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final secondaryText = isDark
            ? AppConstants.darkTextSecondary
            : AppConstants.lightTextSecondary;
        final primaryText =
            isDark ? AppConstants.darkTextPrimary : AppConstants.lightTextPrimary;
        final primaryAccent =
            isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

        return StatefulBuilder(
          builder: (context, setState) {
            final dailyLabel = selectedDailyQuota == 1
                ? '1 photo / day'
                : '$selectedDailyQuota photos / day';
            final reductionLabel = selectedWeeklyDecrement == 1
                ? '-1 photo / week'
                : '-$selectedWeeklyDecrement photos / week';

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
                      'Set your starting daily photo limit and how many photos to step down each week to gradually build trust in your memory.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: secondaryText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Starting Daily Photo Quota selector (1-15, default 5)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Starting Daily Quota',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppConstants.darkSurfaceSecondary
                                : AppConstants.pastelTeal,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            dailyLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: primaryAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Decrease daily quota',
                          onPressed: selectedDailyQuota > 1
                              ? () => setState(() => selectedDailyQuota--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                        ),
                        Expanded(
                          child: Slider(
                            value: selectedDailyQuota.toDouble(),
                            min: 1,
                            max: 15,
                            divisions: 14,
                            label: '$selectedDailyQuota',
                            onChanged: (value) {
                              setState(
                                () => selectedDailyQuota = value.round(),
                              );
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: 'Increase daily quota',
                          onPressed: selectedDailyQuota < 15
                              ? () => setState(() => selectedDailyQuota++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline_rounded),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Weekly Reduction Amount selector (1-5, default 1)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Weekly Reduction',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppConstants.darkSurfaceSecondary
                                : AppConstants.pastelTeal,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            reductionLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: primaryAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Decrease weekly reduction',
                          onPressed: selectedWeeklyDecrement > 1
                              ? () => setState(() => selectedWeeklyDecrement--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                        ),
                        Expanded(
                          child: Slider(
                            value: selectedWeeklyDecrement.toDouble(),
                            min: 1,
                            max: 5,
                            divisions: 4,
                            label: '-$selectedWeeklyDecrement',
                            onChanged: (value) {
                              setState(
                                () => selectedWeeklyDecrement = value.round(),
                              );
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: 'Increase weekly reduction',
                          onPressed: selectedWeeklyDecrement < 5
                              ? () => setState(() => selectedWeeklyDecrement++)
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
                    healingProvider.enableHealingMode(
                      initialDailyQuota: selectedDailyQuota,
                      weeklyDecrement: selectedWeeklyDecrement,
                    );
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Healing Mode started: $selectedDailyQuota/day (-$selectedWeeklyDecrement/week).',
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

  /// Step 1 of Reset Today's Quota flow.
  void _showResetQuotaStepOneDialog(BuildContext context) {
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
              const Expanded(child: Text("Reset Today's Quota?")),
            ],
          ),
          content: Text(
            "This will reset today's photo counter back to ${healingProvider.currentDailyQuota}. If anxiety feels high right now, consider taking a calm breath in the Calming Center first.",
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
                _showResetQuotaStepTwoDialog(context);
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  /// Step 2 (Final Confirmation) of Reset Today's Quota flow.
  void _showResetQuotaStepTwoDialog(BuildContext context) {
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
              Icon(Icons.help_outline_rounded, color: accent, size: 24),
              const SizedBox(width: 8),
              const Expanded(child: Text('Are You Sure?')),
            ],
          ),
          content: Text(
            "Resetting will clear today's photo count and restore all ${healingProvider.currentDailyQuota} photos for today. Are you sure you want to proceed?",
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
                healingProvider.resetTodayQuota();
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text("Today's photo quota has been reset."),
                      duration: Duration(seconds: 2),
                    ),
                  );
              },
              child: const Text('Yes, Reset'),
            ),
          ],
        );
      },
    );
  }

  /// Step 1 of Pause / Turn Off Healing Mode flow.
  void _showPauseStepOneDialog(BuildContext context) {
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
                _showPauseStepTwoDialog(context);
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

  /// Step 2 (Final Confirmation) of Pause / Turn Off Healing Mode flow.
  void _showPauseStepTwoDialog(BuildContext context) {
    showSosOverlayDialog<void>(
      context: context,
      onSosPressed: onOpenCalmingCenter,
      dialogBuilder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final warningAccent = isDark
            ? AppConstants.sosDarkBackground
            : AppConstants.sosLightBackground;
        final warningForeground = isDark
            ? AppConstants.sosDarkForeground
            : AppConstants.sosLightForeground;

        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: warningAccent, size: 24),
              const SizedBox(width: 8),
              const Expanded(child: Text('Are You Sure?')),
            ],
          ),
          content: Text(
            'Turning off Healing Mode will reset your current progress and week streak. You can always start fresh later if you choose to pause now.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: warningAccent,
                foregroundColor: warningForeground,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                healingProvider.disableHealingMode();
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Healing Mode turned off. You can restart anytime.',
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
              },
              child: const Text('Yes, Turn Off'),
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
              ? () => _showPauseStepOneDialog(context)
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
              onPressed: () => _showResetQuotaStepOneDialog(context),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text(
                'Reset Quota',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Week ${healingProvider.weekNumber} • ${healingProvider.remainingPhotosToday} / ${healingProvider.currentDailyQuota} photos left today',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: primaryTextColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isDark
                    ? AppConstants.darkSurfaceSecondary
                    : AppConstants.lightSurfaceSecondary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '-${healingProvider.weeklyDecrement}/week',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: secondaryTextColor,
                ),
              ),
            ),
          ],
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
