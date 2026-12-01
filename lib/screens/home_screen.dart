import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_constants.dart';
import '../debug/admin_debug_panel.dart';
import '../models/check_item.dart';
import '../providers/checklist_provider.dart';
import '../providers/healing_provider.dart';
import '../providers/theme_provider.dart';
import '../services/nfc_service.dart';
import '../widgets/add_task_dialog.dart';
import '../widgets/check_item_tile.dart';
import '../widgets/checklist_progress_card.dart';
import '../widgets/empty_checklist_view.dart';
import '../widgets/healing_mode_card.dart';
import '../widgets/sos_button.dart';
import 'calming_center_screen.dart';
import 'insights_screen.dart';
import 'worry_journal_screen.dart';

/// Main screen of the Anxiety app.
/// Displays home verification tasks, reassuring progress indicators,
/// passive NFC verification, and mode transitions between Daily Routine
/// and Vacation Mode.
class HomeScreen extends StatefulWidget {
  final NfcService? nfcService;

  const HomeScreen({
    super.key,
    this.nfcService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<String>? _nfcSubscription;
  bool _isLinkingNfc = false;

  NfcService get _nfcService => widget.nfcService ?? NfcService.instance;

  @override
  void initState() {
    super.initState();
    _nfcSubscription = _nfcService.tagStream.listen(_handlePassiveNfcTag);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initPassiveNfc();
    });
  }

  @override
  void dispose() {
    _nfcSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initPassiveNfc() async {
    await _nfcService.startPassiveListening();
    final initialTagId = await _nfcService.getInitialTagId();
    if (initialTagId != null && mounted) {
      _handlePassiveNfcTag(initialTagId);
    }
  }

  void _handlePassiveNfcTag(String tagId) {
    if (_isLinkingNfc || !mounted) return;

    final checklistProvider =
        Provider.of<ChecklistProvider>(context, listen: false);
    final matched = checklistProvider.verifyByNfcTag(tagId);
    if (matched != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Verified via NFC: ${matched.title}'),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _handleManageNfc(
    BuildContext context,
    ChecklistProvider checklistProvider,
    CheckItem item,
  ) async {
    if (item.nfcTagId != null) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final theme = Theme.of(dialogContext);
          final isDark = theme.brightness == Brightness.dark;
          final accent =
              isDark ? AppConstants.accentMint : AppConstants.primaryTeal;
          final warningColor = isDark
              ? AppConstants.sosDarkBackground
              : AppConstants.sosLightBackground;

          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.nfc_rounded, color: accent, size: 24),
                const SizedBox(width: 8),
                const Expanded(child: Text('NFC Tag Linked')),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tapping this NFC tag will automatically verify "${item.title}" without needing a photo.',
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppConstants.darkSurfaceSecondary
                        : AppConstants.lightSurfaceSecondary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Tag ID: ${item.nfcTagId}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(foregroundColor: warningColor),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  checklistProvider.unlinkNfcTag(item.id);
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content:
                            Text('Unlinked NFC tag from "${item.title}".'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                },
                child: const Text('Unlink Tag'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
      return;
    }

    // Unlinked task: pause passive auto-verify and capture the next scanned tag.
    _isLinkingNfc = true;
    StreamSubscription<String>? linkSub;
    String? scannedTagId;

    try {
      await _nfcService.startPassiveListening();
      if (!context.mounted) {
        return;
      }

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final theme = Theme.of(dialogContext);
          final isDark = theme.brightness == Brightness.dark;
          final accent =
              isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

          linkSub ??= _nfcService.tagStream.listen((tagId) {
            scannedTagId = tagId;
            linkSub?.cancel();
            linkSub = null;
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
          });

          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.nfc_rounded, color: accent, size: 24),
                const SizedBox(width: 8),
                const Expanded(child: Text('Link NFC Tag')),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark
                        ? AppConstants.accentMint.withValues(alpha: 0.16)
                        : AppConstants.pastelTeal,
                  ),
                  child: Icon(Icons.nfc_rounded, size: 38, color: accent),
                ),
                const SizedBox(height: 16),
                Text(
                  'Tap an NFC tag to link with this task',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Hold the back of your phone near your physical NFC sticker for "${item.title}".',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppConstants.darkTextSecondary
                        : AppConstants.lightTextSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      );
    } finally {
      await linkSub?.cancel();
      _isLinkingNfc = false;
    }

    if (scannedTagId != null && mounted) {
      checklistProvider.linkNfcTag(item.id, scannedTagId!);
      ScaffoldMessenger.of(this.context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Linked NFC tag to "${item.title}".'),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _confirmModeSwitch({
    required BuildContext context,
    required bool switchToVacation,
    required ChecklistProvider checklistProvider,
    required HealingProvider healingProvider,
  }) async {
    if (checklistProvider.isVacationMode == switchToVacation) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final accent =
            isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

        return AlertDialog(
          title: Row(
            children: [
              Icon(
                switchToVacation ? Icons.luggage_rounded : Icons.home_rounded,
                color: accent,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  switchToVacation
                      ? 'Switch to Vacation Mode?'
                      : 'Return to Daily Routine?',
                ),
              ),
            ],
          ),
          content: Text(
            switchToVacation
                ? "Switching to Vacation Mode will cancel today's daily mode progress and stats, and clear all current task completions (including checkmarks, photos, and NFC badges) so you can start your vacation checklist cleanly.\n\nPrevious days' history stays safe, and the Worry Journal remains available."
                : 'Returning to Daily Routine will clear all Vacation Mode task completions, NFC badges, and photos, and resume normal daily tracking.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                switchToVacation ? 'Switch to Vacation' : 'Return to Daily',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    if (switchToVacation) {
      checklistProvider.enterVacationMode();
      healingProvider.pauseForVacation();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Switched to Vacation Mode. Daily tracking is paused.'),
            duration: Duration(seconds: 2),
          ),
        );
    } else {
      checklistProvider.exitVacationMode();
      healingProvider.resumeFromVacation();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Returned to Daily Routine. Daily tracking resumed.'),
            duration: Duration(seconds: 2),
          ),
        );
    }
  }

  void _showResetConfirmation(
    BuildContext context,
    ChecklistProvider checklistProvider,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.restart_alt_rounded, color: AppConstants.primaryTeal),
              SizedBox(width: 8),
              Text(AppConstants.resetDialogTitle),
            ],
          ),
          content: const Text(AppConstants.resetDialogContent),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                checklistProvider.resetCurrentList();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Active routine has been reset for a fresh check.',
                    ),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              child: const Text('Reset List'),
            ),
          ],
        );
      },
    );
  }

  void _openAddTaskDialog(
    BuildContext context,
    ChecklistProvider checklistProvider,
  ) {
    showDialog(
      context: context,
      builder: (_) => AddTaskDialog(
        initialIsVacation: checklistProvider.isVacationMode,
        onAdd: (title, isVacation) {
          checklistProvider.addTask(
            title: title,
            isVacationItem: isVacation,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Added "$title" to checklist.'),
              duration: const Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }

  void _handleSosPressed(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CalmingCenterScreen(),
      ),
    );
  }

  void _showQuotaReachedDialog(BuildContext context) {
    showSosOverlayDialog<void>(
      context: context,
      onSosPressed: () => _handleSosPressed(context),
      dialogBuilder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final accent =
            isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.spa_rounded, color: accent, size: 24),
              const SizedBox(width: 8),
              const Expanded(child: Text('Daily Photo Quota Reached')),
            ],
          ),
          content: Text(
            "You've reached your photo quota for today. Trust your memory—you've got this. Your quota will refresh tomorrow.",
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _handleSosPressed(context);
              },
              child: const Text('Open Calming Center'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Got It'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleCapturePhoto(
    BuildContext context,
    ChecklistProvider checklistProvider,
    HealingProvider healingProvider,
    CheckItem item,
  ) async {
    healingProvider.evaluateRollovers();

    if (!healingProvider.canTakePhoto) {
      _showQuotaReachedDialog(context);
      return;
    }

    final attached = await checklistProvider.captureAndAttachPhoto(item.id);
    if (attached) {
      healingProvider.recordPhotoTaken();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Photo evidence saved for "${item.title}".'),
              duration: const Duration(seconds: 2),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final checklistProvider = Provider.of<ChecklistProvider>(context);
    final healingProvider = Provider.of<HealingProvider>(context);

    final isDark = themeProvider.isDarkMode;
    final isVacation = checklistProvider.isVacationMode;
    final items = checklistProvider.currentItems;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: themeProvider.isDarkMode
                    ? AppConstants.accentMint.withValues(alpha: 0.18)
                    : AppConstants.pastelTeal,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.shield_outlined,
                size: 20,
                color: themeProvider.isDarkMode
                    ? AppConstants.accentMint
                    : AppConstants.primaryTeal,
              ),
            ),
            const SizedBox(width: 10),
            const Text(AppConstants.appName),
          ],
        ),
        actions: [
          // Progress & Insights Button
          IconButton(
            tooltip: 'Progress & Insights',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const InsightsScreen(),
                ),
              );
            },
          ),

          // CBT Worry Journal Button
          IconButton(
            tooltip: 'Worry Journal',
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WorryJournalScreen(),
                ),
              );
            },
          ),

          // Theme Toggle Button
          IconButton(
            tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () => themeProvider.toggleTheme(),
          ),

          // Reset Current List Button
          IconButton(
            tooltip: 'Reset List',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: items.isEmpty
                ? null
                : () => _showResetConfirmation(context, checklistProvider),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Mode Selector Bar (Daily Routine vs Vacation Mode)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark
                    ? AppConstants.darkSurfaceSecondary
                    : AppConstants.lightSurfaceSecondary,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? AppConstants.darkBorder
                      : AppConstants.lightBorder,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeTabButton(
                      title: 'Daily Routine',
                      icon: Icons.home_rounded,
                      isActive: !isVacation,
                      onTap: () => _confirmModeSwitch(
                        context: context,
                        switchToVacation: false,
                        checklistProvider: checklistProvider,
                        healingProvider: healingProvider,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _ModeTabButton(
                      title: 'Vacation Mode',
                      icon: Icons.luggage_rounded,
                      isActive: isVacation,
                      onTap: () => _confirmModeSwitch(
                        context: context,
                        switchToVacation: true,
                        checklistProvider: checklistProvider,
                        healingProvider: healingProvider,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Calm Vacation Mode Active Indicator Banner
            if (isVacation)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppConstants.darkCompletedCard
                      : AppConstants.pastelTeal.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? AppConstants.accentMint.withValues(alpha: 0.45)
                        : AppConstants.softSage,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.luggage_rounded,
                      size: 20,
                      color: isDark
                          ? AppConstants.accentMint
                          : AppConstants.primaryTeal,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Vacation Mode Active',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? AppConstants.accentMint
                                      : AppConstants.primaryTeal,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Daily streaks, Healing Mode stats, and 48-hour photo cleanup are paused. Worry Journal remains available.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  height: 1.35,
                                  color: isDark
                                      ? AppConstants.darkTextPrimary
                                      : AppConstants.lightTextPrimary,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Main Content Area
            Expanded(
              child: items.isEmpty
                  ? EmptyChecklistView(
                      isVacationMode: isVacation,
                      onAddTask: () =>
                          _openAddTaskDialog(context, checklistProvider),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        // Mindful Progress Summary Card
                        ChecklistProgressCard(
                          completedCount: checklistProvider.completedCount,
                          totalCount: checklistProvider.totalCount,
                          progress: checklistProvider.progress,
                          isVacationMode: isVacation,
                        ),
                        if (!isVacation) ...[
                          const SizedBox(height: 12),

                          // Healing Mode Weekly Quota Card (paused during Vacation Mode)
                          HealingModeCard(
                            healingProvider: healingProvider,
                            onOpenCalmingCenter: () =>
                                _handleSosPressed(context),
                          ),
                        ],
                        const SizedBox(height: 16),

                        // Section Header
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isVacation
                                    ? 'Vacation Checks'
                                    : 'Daily Checkpoints',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? AppConstants.darkTextSecondary
                                          : AppConstants.lightTextSecondary,
                                      letterSpacing: 0.5,
                                    ),
                              ),
                              Text(
                                '${checklistProvider.completedCount}/${checklistProvider.totalCount} completed',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: isDark
                                          ? AppConstants.darkTextSecondary
                                          : AppConstants.lightTextSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Task Item Tiles
                        ...items.map(
                          (item) => CheckItemTile(
                            key: ValueKey(item.id),
                            item: item,
                            onToggle: () =>
                                checklistProvider.toggleTask(item.id),
                            onDelete: () =>
                                checklistProvider.deleteTask(item.id),
                            onCapturePhoto: () => _handleCapturePhoto(
                              context,
                              checklistProvider,
                              healingProvider,
                              item,
                            ),
                            onRemovePhoto: () =>
                                checklistProvider.removePhotoFromTask(item.id),
                            onManageNfc: () => _handleManageNfc(
                              context,
                              checklistProvider,
                              item,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final useCompactFab = constraints.maxWidth < 340 || textScale > 1.15;

            return SizedBox(
              width: double.infinity,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: SosButton(
                      onPressed: () => _handleSosPressed(context),
                      onLongPress: () => AdminDebugPanel.show(context),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: useCompactFab
                        ? FloatingActionButton(
                            tooltip: 'Add Task',
                            onPressed: () =>
                                _openAddTaskDialog(context, checklistProvider),
                            child: const Icon(Icons.add_rounded),
                          )
                        : FloatingActionButton.extended(
                            onPressed: () =>
                                _openAddTaskDialog(context, checklistProvider),
                            extendedPadding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            extendedIconLabelSpacing: 6,
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: const Text(
                              'Add Task',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Custom segmented mode tab button with gentle animations.
class _ModeTabButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.title,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final activeBg =
        isDark ? AppConstants.accentMint : AppConstants.primaryTeal;
    final activeFg = isDark ? AppConstants.darkBackground : Colors.white;

    final inactiveFg = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: activeBg.withValues(alpha: 0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isActive ? activeFg : inactiveFg,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? activeFg : inactiveFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
