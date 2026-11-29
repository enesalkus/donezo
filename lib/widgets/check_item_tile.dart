import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constants/app_constants.dart';
import '../models/check_item.dart';

/// Interactive card widget for a single verification task.
/// Designed with calming aesthetics, a reassuring timestamp badge,
/// and optional photo evidence capture & preview to help reduce
/// repetitive checking compulsions.
class CheckItemTile extends StatelessWidget {
  final CheckItem item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback? onCapturePhoto;
  final VoidCallback? onRemovePhoto;
  final VoidCallback? onManageNfc;

  const CheckItemTile({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onDelete,
    this.onCapturePhoto,
    this.onRemovePhoto,
    this.onManageNfc,
  });

  String _formatTimestamp(DateTime dateTime) {
    final now = DateTime.now();
    final isToday = now.year == dateTime.year &&
        now.month == dateTime.month &&
        now.day == dateTime.day;

    final timeString = DateFormat('hh:mm a').format(dateTime);
    return isToday
        ? 'Verified today at $timeString'
        : 'Verified: ${DateFormat('MMM d, hh:mm a').format(dateTime)}';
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

  void _showPhotoViewerDialog(BuildContext context, File photoFile) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final surfaceColor =
            isDark ? AppConstants.darkSurface : AppConstants.lightSurface;
        final borderColor =
            isDark ? AppConstants.darkBorder : AppConstants.lightBorder;
        final primaryTextColor = isDark
            ? AppConstants.darkTextPrimary
            : AppConstants.lightTextPrimary;
        final secondaryTextColor = isDark
            ? AppConstants.darkTextSecondary
            : AppConstants.lightTextSecondary;
        final removeColor = isDark
            ? AppConstants.sosDarkBackground
            : AppConstants.sosLightBackground;

        return Dialog.fullscreen(
          backgroundColor:
              isDark ? AppConstants.darkBackground : AppConstants.lightBackground,
          child: SafeArea(
            child: Column(
              children: [
                // Header with task title, timestamp, and quick close icon
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    border: Border(
                      bottom: BorderSide(color: borderColor, width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: primaryTextColor,
                              ),
                            ),
                            if (item.completedAt != null) ...[
                              const SizedBox(height: 4),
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
                                  Expanded(
                                    child: Text(
                                      _formatTimestamp(item.completedAt!),
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? AppConstants.accentMint
                                            : AppConstants.sereneGreen,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: Icon(
                          Icons.close_rounded,
                          color: secondaryTextColor,
                        ),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                      ),
                    ],
                  ),
                ),

                // Zoomable photo evidence preview
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: InteractiveViewer(
                          minScale: 1.0,
                          maxScale: 4.0,
                          child: Image.file(
                            photoFile,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Center(
                              child: Text(
                                'Unable to load photo evidence.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: secondaryTextColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom action bar: Retake, Remove, Close
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    border: Border(
                      top: BorderSide(color: borderColor, width: 1),
                    ),
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (onCapturePhoto != null)
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            onCapturePhoto?.call();
                          },
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Retake'),
                        ),
                      if (onRemovePhoto != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: removeColor,
                            side: BorderSide(color: removeColor),
                          ),
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            onRemovePhoto?.call();
                          },
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                          label: const Text('Remove'),
                        ),
                      FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final isDone = item.isCompleted;
    final photoPath = item.photoPath;
    final photoFile = photoPath != null ? File(photoPath) : null;
    final hasValidPhoto = photoFile != null && photoFile.existsSync();

    final cardBg = isDone
        ? (isDark
            ? AppConstants.darkCompletedCard
            : AppConstants.lightCompletedCard)
        : (isDark ? AppConstants.darkSurface : AppConstants.lightSurface);

    final borderColor = isDone
        ? (isDark
            ? AppConstants.accentMint.withValues(alpha: 0.5)
            : AppConstants.softSage)
        : (isDark ? AppConstants.darkBorder : AppConstants.lightBorder);

    final actionIconColor = isDark
        ? AppConstants.darkTextSecondary.withValues(alpha: 0.75)
        : AppConstants.lightTextSecondary.withValues(alpha: 0.75);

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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
                            Expanded(
                              child: Text(
                                _formatTimestamp(item.completedAt!),
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppConstants.accentMint
                                      : AppConstants.sereneGreen,
                                ),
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
                                ? AppConstants.darkTextSecondary
                                    .withValues(alpha: 0.7)
                                : AppConstants.lightTextSecondary
                                    .withValues(alpha: 0.7),
                          ),
                        ),

                      // Calming "NFC Verified" badge when physically verified via NFC
                      if (isDone && item.verifiedByNfc) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppConstants.accentMint.withValues(alpha: 0.18)
                                : AppConstants.pastelTeal,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.nfc_rounded,
                                size: 13,
                                color: isDark
                                    ? AppConstants.accentMint
                                    : AppConstants.sereneGreen,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'NFC Verified',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? AppConstants.accentMint
                                      : AppConstants.sereneGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Rounded Photo Evidence Thumbnail Preview (when attached)
                if (hasValidPhoto) ...[
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'View photo evidence',
                    child: Semantics(
                      button: true,
                      label: 'View photo evidence for ${item.title}',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _showPhotoViewerDialog(context, photoFile),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark
                                  ? AppConstants.accentMint
                                      .withValues(alpha: 0.65)
                                  : AppConstants.primaryTeal
                                      .withValues(alpha: 0.45),
                              width: 1.4,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8.5),
                            child: Image.file(
                              photoFile,
                              fit: BoxFit.cover,
                              width: 42,
                              height: 42,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.broken_image_outlined,
                                size: 20,
                                color: actionIconColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

                // Subtle NFC Tag Link / Manage Action Button
                if (onManageNfc != null)
                  IconButton(
                    tooltip: item.nfcTagId != null
                        ? 'NFC tag linked'
                        : 'Link NFC tag',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    icon: Icon(
                      Icons.nfc_rounded,
                      size: 20,
                      color: item.nfcTagId != null
                          ? (isDark
                              ? AppConstants.accentMint
                              : AppConstants.primaryTeal)
                          : actionIconColor,
                    ),
                    onPressed: onManageNfc,
                  ),

                // Camera Action Button
                if (onCapturePhoto != null)
                  IconButton(
                    tooltip: hasValidPhoto
                        ? 'Retake photo evidence'
                        : 'Attach photo evidence',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    icon: Icon(
                      Icons.camera_alt_outlined,
                      size: 20,
                      color: hasValidPhoto
                          ? (isDark
                              ? AppConstants.accentMint
                              : AppConstants.primaryTeal)
                          : actionIconColor,
                    ),
                    onPressed: onCapturePhoto,
                  ),

                // Delete Action Button
                IconButton(
                  tooltip: 'Delete task',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: isDark
                        ? AppConstants.darkTextSecondary.withValues(alpha: 0.6)
                        : AppConstants.lightTextSecondary
                            .withValues(alpha: 0.6),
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
