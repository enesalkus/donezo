import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// Reassuring empty state when no tasks exist in the active routine.
class EmptyChecklistView extends StatelessWidget {
  final bool isVacationMode;
  final VoidCallback onAddTask;

  const EmptyChecklistView({
    super.key,
    required this.isVacationMode,
    required this.onAddTask,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? AppConstants.darkSurfaceSecondary
                    : AppConstants.pastelTeal.withValues(alpha: 0.5),
              ),
              child: Icon(
                isVacationMode
                    ? Icons.luggage_rounded
                    : Icons.task_alt_rounded,
                size: 48,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isVacationMode
                  ? 'No Vacation Tasks Yet'
                  : 'No Daily Tasks Yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppConstants.darkTextPrimary
                    : AppConstants.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add the items you typically feel the urge to double-check before leaving.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark
                    ? AppConstants.darkTextSecondary
                    : AppConstants.lightTextSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: onAddTask,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add First Task'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.primary,
                side: BorderSide(color: theme.colorScheme.primary),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
