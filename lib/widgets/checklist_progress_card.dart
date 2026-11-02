import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// Calming progress summary card that encourages mindful verification
/// without creating urgency or anxiety.
class ChecklistProgressCard extends StatelessWidget {
  final int completedCount;
  final int totalCount;
  final double progress;
  final bool isVacationMode;

  const ChecklistProgressCard({
    super.key,
    required this.completedCount,
    required this.totalCount,
    required this.progress,
    required this.isVacationMode,
  });

  String _getMindfulMessage() {
    if (totalCount == 0) {
      return 'No tasks currently in this list. Feel free to add one!';
    }
    if (completedCount == 0) {
      return 'Take a deep, slow breath. Check items one at a time.';
    }
    if (completedCount < totalCount) {
      return 'Doing well. Be present in the moment—there is no rush.';
    }
    return isVacationMode
        ? 'All vacation checks verified! Your home is secure for your trip.'
        : 'All verified! Your home is secure. You can leave with peace of mind.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isAllDone = totalCount > 0 && completedCount == totalCount;

    final containerColor = isAllDone
        ? (isDark
            ? AppConstants.darkCompletedCard
            : AppConstants.lightCompletedCard)
        : (isDark ? AppConstants.darkSurface : AppConstants.lightSurface);

    final borderColor = isAllDone
        ? (isDark ? AppConstants.accentMint : AppConstants.softSage)
        : (isDark ? AppConstants.darkBorder : AppConstants.lightBorder);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isAllDone
                        ? Icons.check_circle_rounded
                        : (isVacationMode
                            ? Icons.beach_access_rounded
                            : Icons.home_rounded),
                    color: isAllDone
                        ? (isDark
                            ? AppConstants.accentMint
                            : AppConstants.sereneGreen)
                        : theme.colorScheme.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isVacationMode
                        ? AppConstants.vacationModeTitle
                        : AppConstants.dailyRoutineTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppConstants.darkTextPrimary
                          : AppConstants.lightTextPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isAllDone
                      ? (isDark
                          ? AppConstants.accentMint.withValues(alpha: 0.2)
                          : AppConstants.pastelTeal)
                      : (isDark
                          ? AppConstants.darkSurfaceSecondary
                          : AppConstants.lightSurfaceSecondary),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$completedCount of $totalCount Done',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isAllDone
                        ? (isDark
                            ? AppConstants.accentMint
                            : AppConstants.primaryTeal)
                        : (isDark
                            ? AppConstants.darkTextSecondary
                            : AppConstants.lightTextSecondary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: isDark
                  ? AppConstants.darkSurfaceSecondary
                  : AppConstants.lightSurfaceSecondary,
              valueColor: AlwaysStoppedAnimation<Color>(
                isAllDone
                    ? (isDark
                        ? AppConstants.accentMint
                        : AppConstants.sereneGreen)
                    : theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _getMindfulMessage(),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isDark
                  ? AppConstants.darkTextSecondary
                  : AppConstants.lightTextSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
