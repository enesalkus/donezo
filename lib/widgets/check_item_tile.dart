import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constants/app_constants.dart';
import '../models/check_item.dart';

/// Interactive card widget for a single verification task.
/// Designed with calming aesthetics and a reassuring timestamp badge
/// to help reduce repetitive checking compulsions.
class CheckItemTile extends StatelessWidget {
  final CheckItem item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const CheckItemTile({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onDelete,
  });

  String _formatTimestamp(DateTime dateTime) {
    final now = DateTime.now();
    final isToday = now.year == dateTime.year &&
        now.month == dateTime.month &&
        now.day == dateTime.day;

    final timeString = DateFormat('hh:mm a').format(dateTime);
    return isToday ? 'Verified today at $timeString' : 'Verified: ${DateFormat('MMM d, hh:mm a').format(dateTime)}';
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: const Text('Delete Task?'),
          content: Text(
            'Are you sure you want to remove "${item.title}" from your checklist?',
            style: theme.textTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.redAccent,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onDelete();
              },
              child: const Text('Delete'),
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

    final isDone = item.isCompleted;

    final cardBg = isDone
        ? (isDark
            ? AppConstants.darkCompletedCard
            : AppConstants.lightCompletedCard)
        : (isDark ? AppConstants.darkSurface : AppConstants.lightSurface);

    final borderColor = isDone
        ? (isDark ? AppConstants.accentMint.withValues(alpha: 0.5) : AppConstants.softSage)
        : (isDark ? AppConstants.darkBorder : AppConstants.lightBorder);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Custom Calm Animated Check Circle
                GestureDetector(
                  onTap: onToggle,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDone
                          ? (isDark
                              ? AppConstants.accentMint
                              : AppConstants.primaryTeal)
                          : Colors.transparent,
                      border: Border.all(
                        color: isDone
                            ? (isDark
                                ? AppConstants.accentMint
                                : AppConstants.primaryTeal)
                            : (isDark
                                ? AppConstants.darkTextSecondary
                                : AppConstants.lightTextSecondary),
                        width: 2.0,
                      ),
                    ),
                    child: isDone
                        ? Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: isDark
                                ? AppConstants.darkBackground
                                : Colors.white,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 14),

                // Task Details & Timestamp
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 16,
                          fontWeight:
                              isDone ? FontWeight.w500 : FontWeight.w600,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: isDark
                              ? AppConstants.darkTextSecondary
                              : AppConstants.lightTextSecondary,
                          color: isDone
                              ? (isDark
                                  ? AppConstants.darkTextSecondary
                                  : AppConstants.lightTextSecondary)
                              : (isDark
                                  ? AppConstants.darkTextPrimary
                                  : AppConstants.lightTextPrimary),
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Reassuring Time Stamp / Status Badge
                      if (isDone && item.completedAt != null)
                        Row(
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              size: 14,
                              color: isDark
                                  ? AppConstants.accentMint
                                  : AppConstants.sereneGreen,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatTimestamp(item.completedAt!),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppConstants.accentMint
                                    : AppConstants.sereneGreen,
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          'Tap to verify',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: isDark
                                ? AppConstants.darkTextSecondary.withValues(alpha: 0.7)
                                : AppConstants.lightTextSecondary.withValues(alpha: 0.7),
                          ),
                        ),
                    ],
                  ),
                ),

                // Delete Action Button
                IconButton(
                  tooltip: 'Delete task',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: isDark
                        ? AppConstants.darkTextSecondary.withValues(alpha: 0.6)
                        : AppConstants.lightTextSecondary.withValues(alpha: 0.6),
                  ),
                  onPressed: () => _showDeleteConfirmation(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
