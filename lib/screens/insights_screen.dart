import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../constants/app_constants.dart';
import '../models/journal_entry.dart';
import '../providers/checklist_provider.dart';
import '../providers/healing_provider.dart';
import '../providers/journal_provider.dart';

/// Progress & Insights screen providing a calm, encouraging overview of
/// Daily Routine completion, Healing Mode quota step-down progress, and
/// CBT Worry Journal anxiety trends—built entirely with pure Flutter widgets.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final checklistProvider = Provider.of<ChecklistProvider>(context);
    final healingProvider = Provider.of<HealingProvider>(context);
    final journalProvider = Provider.of<JournalProvider>(context);

    final dailyItems = checklistProvider.allItems
        .where((item) => !item.isVacationItem)
        .toList();
    final completedDailyCount =
        dailyItems.where((item) => item.isCompleted).length;
    final isVacationPaused =
        checklistProvider.isVacationMode || healingProvider.isPausedForVacation;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress & Insights'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          physics: const BouncingScrollPhysics(),
          children: [
            if (isVacationPaused) ...[
              const _VacationPausedBanner(),
              const SizedBox(height: 16),
            ],
            _DailyRoutineSummaryCard(
              completedCount: completedDailyCount,
              totalCount: dailyItems.length,
            ),
            const SizedBox(height: 16),
            _HealingProgressCard(
              healingProvider: healingProvider,
              isVacationPaused: isVacationPaused,
            ),
            const SizedBox(height: 16),
            _JournalAnalyticsCard(
              entries: journalProvider.entries,
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtle MindSafe notice banner displayed on InsightsScreen while Vacation Mode
/// has daily tracking and streaks paused.
class _VacationPausedBanner extends StatelessWidget {
  const _VacationPausedBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? AppConstants.darkCompletedCard
            : AppConstants.pastelTeal.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(16),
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
          Icon(Icons.luggage_rounded, size: 20, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Tracking Paused (Vacation Mode)',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Daily routine stats, Healing Mode quotas, and Trust Streak updates are paused while you are away. Your CBT Worry Journal stays active.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.4,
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
    );
  }
}

/// Shared MindSafe styled surface card container for Insights sections.
class _InsightCardShell extends StatelessWidget {
  final Widget child;
  final bool highlightSurface;

  const _InsightCardShell({
    required this.child,
    this.highlightSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = highlightSurface
        ? (isDark
            ? AppConstants.darkCompletedCard
            : AppConstants.lightCompletedCard)
        : (isDark ? AppConstants.darkSurface : AppConstants.lightSurface);
    final borderColor = highlightSurface
        ? (isDark
            ? AppConstants.accentMint.withValues(alpha: 0.55)
            : AppConstants.softSage)
        : (isDark ? AppConstants.darkBorder : AppConstants.lightBorder);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Card 1: Daily Routine completion summary.
class _DailyRoutineSummaryCard extends StatelessWidget {
  final int completedCount;
  final int totalCount;

  const _DailyRoutineSummaryCard({
    required this.completedCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryAccent =
        isDark ? AppConstants.accentMint : AppConstants.primaryTeal;
    final primaryText =
        isDark ? AppConstants.darkTextPrimary : AppConstants.lightTextPrimary;
    final secondaryText = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    final hasTasks = totalCount > 0;
    final progress = hasTasks ? completedCount / totalCount : 0.0;
    final percent = (progress * 100).round();
    final isAllDone = hasTasks && completedCount == totalCount;

    return _InsightCardShell(
      highlightSurface: isAllDone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppConstants.accentMint.withValues(alpha: 0.16)
                      : AppConstants.pastelTeal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.task_alt_rounded,
                  size: 20,
                  color: primaryAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Daily Routine Summary',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
              ),
              if (hasTasks)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isAllDone
                        ? (isDark
                            ? AppConstants.accentMint.withValues(alpha: 0.2)
                            : AppConstants.pastelTeal)
                        : (isDark
                            ? AppConstants.darkSurfaceSecondary
                            : AppConstants.lightSurfaceSecondary),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$percent%',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isAllDone
                          ? (isDark
                              ? AppConstants.accentMint
                              : AppConstants.sereneGreen)
                          : primaryAccent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasTasks)
            Text(
              'No daily tasks yet. Add your everyday check-in items on the Home screen to see your progress here.',
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.45,
                color: secondaryText,
              ),
            )
          else ...[
            Text(
              '$completedCount / $totalCount tasks completed',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 10),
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
                      : primaryAccent,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isAllDone
                  ? 'Every daily check is verified. Leave with peace of mind.'
                  : 'Steady progress—check once and trust your verification.',
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.4,
                color: secondaryText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Card 2: Healing Mode weekly quota progression & reduction metrics.
class _HealingProgressCard extends StatelessWidget {
  final HealingProvider healingProvider;
  final bool isVacationPaused;

  const _HealingProgressCard({
    required this.healingProvider,
    this.isVacationPaused = false,
  });

  int _calculateReductionPercent() {
    final initial = healingProvider.initialDailyQuota;
    final current = healingProvider.currentDailyQuota;
    if (initial <= 0) return 0;
    return (((initial - current) / initial) * 100).clamp(0, 100).round();
  }

  String _formatDays(int days) => days == 1 ? '1 day' : '$days days';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isActive = healingProvider.isEnabled;

    final statusColor =
        isDark ? AppConstants.accentMint : AppConstants.sereneGreen;
    final primaryAccent =
        isDark ? AppConstants.accentMint : AppConstants.primaryTeal;
    final primaryText =
        isDark ? AppConstants.darkTextPrimary : AppConstants.lightTextPrimary;
    final secondaryText = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    final reductionPercent = _calculateReductionPercent();
    final streakDays = healingProvider.healingStreakDays;
    final bestStreakDays = healingProvider.bestHealingStreakDays;

    return _InsightCardShell(
      highlightSurface: isActive,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isActive
                      ? statusColor.withValues(alpha: isDark ? 0.18 : 0.14)
                      : (isDark
                          ? AppConstants.darkSurfaceSecondary
                          : AppConstants.pastelTeal),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.spa_rounded,
                  size: 20,
                  color: isActive ? statusColor : primaryAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Healing Mode Progress',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
              ),
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: isDark ? 0.2 : 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isVacationPaused
                        ? 'Week ${healingProvider.weekNumber} • Paused'
                        : 'Week ${healingProvider.weekNumber}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (!isActive) ...[
            Text(
              'Healing Mode is currently inactive. Enable Healing Mode on the Home screen whenever you are ready to track gradual daily photo quota reductions.',
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.45,
                color: secondaryText,
              ),
            ),
            if (bestStreakDays > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppConstants.darkSurfaceSecondary
                      : AppConstants.pastelTeal.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.spa_outlined,
                      size: 16,
                      color: primaryAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Best streak: ${_formatDays(bestStreakDays)}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: primaryAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Daily Quota Shift',
                    value:
                        '${healingProvider.initialDailyQuota} → ${healingProvider.currentDailyQuota} photos/day',
                    accentText: '$reductionPercent% reduction',
                    accentColor: statusColor,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    label: "Today's Usage",
                    value:
                        '${healingProvider.photosUsedToday} / ${healingProvider.currentDailyQuota} used today',
                    accentText:
                        '${healingProvider.remainingPhotosToday} remaining',
                    accentColor: primaryAccent,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Non-Punitive Trust Streak Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? AppConstants.darkSurfaceSecondary
                    : AppConstants.lightSurfaceSecondary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: isDark ? 0.18 : 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      size: 18,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Trust Streak',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: secondaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatDays(streakDays)} without quota reset',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Best: ${_formatDays(bestStreakDays)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Card 3: CBT Worry Journal analytics & pure Flutter paired-bar chart.
class _JournalAnalyticsCard extends StatelessWidget {
  final List<JournalEntry> entries;

  const _JournalAnalyticsCard({required this.entries});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryAccent =
        isDark ? AppConstants.accentMint : AppConstants.primaryTeal;
    final statusColor =
        isDark ? AppConstants.accentMint : AppConstants.sereneGreen;
    final primaryText =
        isDark ? AppConstants.darkTextPrimary : AppConstants.lightTextPrimary;
    final secondaryText = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    final hasEntries = entries.isNotEmpty;

    double avgBefore = 0;
    double avgAfter = 0;
    if (hasEntries) {
      final totalBefore =
          entries.fold<int>(0, (sum, entry) => sum + entry.anxietyBefore);
      final totalAfter =
          entries.fold<int>(0, (sum, entry) => sum + entry.anxietyAfter);
      avgBefore = totalBefore / entries.length;
      avgAfter = totalAfter / entries.length;
    }

    final avgDelta = avgAfter - avgBefore;
    final bool improved = avgDelta < 0;
    final String dropLabel;
    if (avgDelta < 0) {
      dropLabel = '-${avgDelta.abs().toStringAsFixed(1)} pts';
    } else if (avgDelta > 0) {
      dropLabel = '+${avgDelta.toStringAsFixed(1)} pts';
    } else {
      dropLabel = '0.0 pts';
    }

    // Up to 7 most recent entries ordered chronologically left-to-right.
    final recentChronological = entries.take(7).toList().reversed.toList();

    return _InsightCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppConstants.accentMint.withValues(alpha: 0.16)
                      : AppConstants.pastelTeal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.insights_outlined,
                  size: 20,
                  color: primaryAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'CBT Worry Journal Analytics',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasEntries)
            Text(
              'No saved reflections yet. Log a reflection in the Worry Journal to start seeing your anxiety shifts and calming trends here.',
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.45,
                color: secondaryText,
              ),
            )
          else ...[
            // Summary Metrics Row
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Total Reflections',
                    value: '${entries.length}',
                    accentText:
                        entries.length == 1 ? 'Saved entry' : 'Saved entries',
                    accentColor: secondaryText,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: _MetricTile(
                    label: 'Avg Anxiety Shift',
                    value:
                        '${avgBefore.toStringAsFixed(1)} → ${avgAfter.toStringAsFixed(1)}',
                    accentText: dropLabel,
                    accentColor: improved ? statusColor : secondaryText,
                    highlightBadge: improved,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Chart Title + Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Anxiety Trend (Last ${recentChronological.length})',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LegendDot(
                      color: isDark
                          ? AppConstants.sosDarkBackground
                              .withValues(alpha: 0.85)
                          : AppConstants.sosLightBackground
                              .withValues(alpha: 0.82),
                      label: 'Before',
                      textColor: secondaryText,
                    ),
                    const SizedBox(width: 12),
                    _LegendDot(
                      color: primaryAccent,
                      label: 'After',
                      textColor: secondaryText,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Pure Flutter Paired-Bar Chart
            _AnxietyTrendChart(
              entries: recentChronological,
              isDark: isDark,
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String accentText;
  final Color accentColor;
  final bool highlightBadge;
  final bool isDark;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.accentText,
    required this.accentColor,
    this.highlightBadge = false,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = isDark
        ? AppConstants.darkSurfaceSecondary
        : AppConstants.lightSurfaceSecondary;
    final primaryText =
        isDark ? AppConstants.darkTextPrimary : AppConstants.lightTextPrimary;
    final secondaryText = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: secondaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: primaryText,
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (highlightBadge)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: isDark ? 0.18 : 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                accentText,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
            )
          else
            Text(
              accentText,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: accentColor,
              ),
            ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final Color textColor;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

/// Pure Flutter paired vertical bar chart comparing `anxietyBefore` vs
/// `anxietyAfter` (scaled 1-10) for up to 7 recent journal entries.
class _AnxietyTrendChart extends StatelessWidget {
  final List<JournalEntry> entries;
  final bool isDark;

  const _AnxietyTrendChart({
    required this.entries,
    required this.isDark,
  });

  static const double _maxBarHeight = 112.0;

  @override
  Widget build(BuildContext context) {
    final beforeBarColor = isDark
        ? AppConstants.sosDarkBackground.withValues(alpha: 0.85)
        : AppConstants.sosLightBackground.withValues(alpha: 0.82);
    final afterBarColor =
        isDark ? AppConstants.accentMint : AppConstants.primaryTeal;
    final gridColor = isDark
        ? AppConstants.darkBorder.withValues(alpha: 0.8)
        : AppConstants.lightBorder;
    final labelColor = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
      decoration: BoxDecoration(
        color: isDark
            ? AppConstants.darkSurfaceSecondary.withValues(alpha: 0.55)
            : AppConstants.lightSurfaceSecondary.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Subtle Y-axis scale labels (10, 5, 1)
          SizedBox(
            width: 20,
            height: _maxBarHeight + 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  height: _maxBarHeight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '10',
                        style: TextStyle(fontSize: 10, color: labelColor),
                      ),
                      Text(
                        '5',
                        style: TextStyle(fontSize: 10, color: labelColor),
                      ),
                      Text(
                        '1',
                        style: TextStyle(fontSize: 10, color: labelColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Chart bars + horizontal guide lines
          Expanded(
            child: SizedBox(
              height: _maxBarHeight + 22,
              child: Stack(
                children: [
                  // Subtle horizontal reference lines
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: _maxBarHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Divider(height: 1, thickness: 0.8, color: gridColor),
                        Divider(height: 1, thickness: 0.8, color: gridColor),
                        Divider(height: 1, thickness: 0.8, color: gridColor),
                      ],
                    ),
                  ),

                  // Paired bars for each entry
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: entries.map((entry) {
                      final beforeHeight =
                          (entry.anxietyBefore.clamp(1, 10) / 10.0) *
                              _maxBarHeight;
                      final afterHeight =
                          (entry.anxietyAfter.clamp(1, 10) / 10.0) *
                              _maxBarHeight;
                      final dateLabel = DateFormat('M/d').format(entry.createdAt);

                      return Expanded(
                        child: Tooltip(
                          message:
                              '$dateLabel: ${entry.anxietyBefore} → ${entry.anxietyAfter}',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: _maxBarHeight,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 300),
                                      curve: Curves.easeOut,
                                      width: 10,
                                      height: beforeHeight,
                                      decoration: BoxDecoration(
                                        color: beforeBarColor,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                          top: Radius.circular(5),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 300),
                                      curve: Curves.easeOut,
                                      width: 10,
                                      height: afterHeight,
                                      decoration: BoxDecoration(
                                        color: afterBarColor,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                          top: Radius.circular(5),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 16,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    dateLabel,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: labelColor,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
