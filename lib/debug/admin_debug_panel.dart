import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_constants.dart';
import '../providers/healing_provider.dart';
import '../providers/journal_provider.dart';
import '../services/preferences_service.dart';

/// Isolated, hidden Admin / Debug Control Panel for injecting historical test
/// data and simulating Healing Mode / Trust Streak / Worry Journal scenarios.
///
/// Kept entirely self-contained in `lib/debug/admin_debug_panel.dart` so it can
/// be cleanly removed before production release.
class AdminDebugPanel {
  AdminDebugPanel._();

  /// Opens the hidden Admin / Debug Control Panel dialog.
  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const _AdminDebugDialog(),
    );
  }

  /// Formats [date] as an ISO-8601 calendar date string (`YYYY-MM-DD`).
  static String formatCalendarDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Returns the nearest past calendar date strictly before [beforeDate]
  /// (defaults to today) whose `YYYY-MM-DD` string is not in [occupiedDates].
  static DateTime findNearestEmptyPastDate({
    required Set<String> occupiedDates,
    DateTime? beforeDate,
  }) {
    final anchor = beforeDate ?? DateTime.now();
    var candidate = DateTime(anchor.year, anchor.month, anchor.day)
        .subtract(const Duration(days: 1));

    while (occupiedDates.contains(formatCalendarDate(candidate))) {
      candidate = candidate.subtract(const Duration(days: 1));
    }
    return candidate;
  }
}

class _AdminDebugDialog extends StatefulWidget {
  const _AdminDebugDialog();

  @override
  State<_AdminDebugDialog> createState() => _AdminDebugDialogState();
}

class _AdminDebugDialogState extends State<_AdminDebugDialog> {
  final TextEditingController _triggerController = TextEditingController(
    text: 'Left home and doubted stove',
  );
  final TextEditingController _worryController = TextEditingController(
    text: 'What if I forgot to turn it off?',
  );

  late DateTime _selectedDate;
  final Set<String> _debugMarkedDates = <String>{};

  int _anxietyBefore = 8;
  int _anxietyAfter = 4;
  int _mockPhotosUsed = 2;
  bool _simulateQuotaReset = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    final journalProvider =
        Provider.of<JournalProvider>(context, listen: false);
    final occupied = _collectOccupiedDates(journalProvider);
    _selectedDate = AdminDebugPanel.findNearestEmptyPastDate(
      occupiedDates: occupied,
    );
  }

  @override
  void dispose() {
    _triggerController.dispose();
    _worryController.dispose();
    super.dispose();
  }

  Set<String> _collectOccupiedDates(JournalProvider journalProvider) {
    final dates = <String>{..._debugMarkedDates};
    for (final entry in journalProvider.entries) {
      dates.add(AdminDebugPanel.formatCalendarDate(entry.createdAt));
    }
    return dates;
  }

  void _jumpToNearestEmptyPastDate(JournalProvider journalProvider) {
    final occupied = _collectOccupiedDates(journalProvider);
    final nextEmpty = AdminDebugPanel.findNearestEmptyPastDate(
      occupiedDates: occupied,
      beforeDate: _selectedDate,
    );
    setState(() {
      _selectedDate = nextEmpty;
      _statusMessage =
          'Jumped to empty past date: ${AdminDebugPanel.formatCalendarDate(nextEmpty)}';
    });
  }

  Future<void> _pickManualDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _selectedDate.isAfter(today) ? today : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020, 1, 1),
      lastDate: today,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
        _statusMessage =
            'Selected date: ${AdminDebugPanel.formatCalendarDate(_selectedDate)}';
      });
    }
  }

  void _injectJournalEntry(JournalProvider journalProvider) {
    final trigger = _triggerController.text.trim();
    final worry = _worryController.text.trim();
    if (trigger.isEmpty || worry.isEmpty) {
      setState(() {
        _statusMessage = 'Please enter both Trigger and Anxious Thought.';
      });
      return;
    }

    final historicalTimestamp = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      12,
      0,
    );

    journalProvider.addEntry(
      trigger: trigger,
      worry: worry,
      anxietyBefore: _anxietyBefore,
      anxietyAfter: _anxietyAfter,
      createdAt: historicalTimestamp,
    );

    final dateKey = AdminDebugPanel.formatCalendarDate(_selectedDate);
    setState(() {
      _debugMarkedDates.add(dateKey);
      _statusMessage =
          'Added journal entry for $dateKey ($_anxietyBefore → $_anxietyAfter).';
    });
  }

  Future<void> _applyHealingSimulation(HealingProvider healingProvider) async {
    final prefs = PreferencesService.instance;
    final initialQuota =
        healingProvider.isEnabled ? healingProvider.initialDailyQuota : 5;
    final weeklyDecrement =
        healingProvider.isEnabled ? healingProvider.weeklyDecrement : 1;

    final anchor = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      9,
      0,
    );
    final anchorDateKey = AdminDebugPanel.formatCalendarDate(anchor);

    await prefs.setIsHealingModeEnabled(true);
    await prefs.setHealingInitialDailyQuota(initialQuota);
    await prefs.setHealingCurrentDailyQuota(initialQuota);
    await prefs.setHealingWeeklyDecrement(weeklyDecrement);
    await prefs.setHealingWeekNumber(1);
    await prefs.setHealingWeekStartDate(anchor.toIso8601String());
    await prefs.setHealingLastQuotaDate(anchorDateKey);
    await prefs.setHealingStreakDays(0);
    await prefs.setHealingPhotosUsedToday(
      _simulateQuotaReset ? 0 : _mockPhotosUsed,
    );

    // Reload provider and let evaluateRollovers naturally compute elapsed weeks,
    // quota step-downs, and Trust Streak against DateTime.now().
    await healingProvider.reload();

    if (!mounted) return;
    setState(() {
      _debugMarkedDates.add(anchorDateKey);
      _statusMessage = _simulateQuotaReset
          ? 'Simulated quota reset on $anchorDateKey → Streak: ${healingProvider.healingStreakDays}d, Week ${healingProvider.weekNumber}.'
          : 'Simulated Healing Mode from $anchorDateKey → Week ${healingProvider.weekNumber}, Quota ${healingProvider.currentDailyQuota}/day, Streak ${healingProvider.healingStreakDays}d.';
    });
  }

  Future<void> _refreshProviders(
    HealingProvider healingProvider,
    JournalProvider journalProvider,
  ) async {
    await healingProvider.reload();
    if (!mounted) return;
    setState(() {
      _statusMessage =
          'Providers refreshed (Week ${healingProvider.weekNumber}, ${journalProvider.entries.length} journal entries).';
    });
  }

  void _clearJournalEntries(JournalProvider journalProvider) {
    final existing = journalProvider.entries.toList();
    for (final entry in existing) {
      journalProvider.deleteEntry(entry.id);
    }
    _debugMarkedDates.clear();

    final freshPastDate = AdminDebugPanel.findNearestEmptyPastDate(
      occupiedDates: const <String>{},
    );
    setState(() {
      _selectedDate = freshPastDate;
      _statusMessage = 'Cleared ${existing.length} journal entries.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final journalProvider = Provider.of<JournalProvider>(context);
    final healingProvider = Provider.of<HealingProvider>(context);

    final primaryAccent =
        isDark ? AppConstants.accentMint : AppConstants.primaryTeal;
    final primaryText =
        isDark ? AppConstants.darkTextPrimary : AppConstants.lightTextPrimary;
    final secondaryText = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;
    final sectionSurface = isDark
        ? AppConstants.darkSurfaceSecondary
        : AppConstants.lightSurfaceSecondary;
    final borderColor =
        isDark ? AppConstants.darkBorder : AppConstants.lightBorder;
    final destructiveColor = isDark
        ? AppConstants.sosDarkBackground
        : AppConstants.sosLightBackground;

    final selectedDateKey = AdminDebugPanel.formatCalendarDate(_selectedDate);
    final occupiedDates = _collectOccupiedDates(journalProvider);
    final dateHasData = occupiedDates.contains(selectedDateKey);

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 16, 10),
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      title: Row(
        children: [
          Icon(Icons.bug_report_outlined, color: primaryAccent, size: 22),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Admin Debug Panel',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------------------------------------------------------------
              // Smart Past-Date Selector
              // ---------------------------------------------------------------
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: sectionSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Jump to nearest empty past date',
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          _jumpToNearestEmptyPastDate(journalProvider),
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: primaryAccent,
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _pickManualDate,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selected Past Date (Tap to pick)',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: secondaryText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    selectedDateKey,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: primaryText,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (dateHasData
                                              ? secondaryText
                                              : primaryAccent)
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      dateHasData ? 'Has data' : 'Empty',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: dateHasData
                                            ? secondaryText
                                            : primaryAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Pick date manually',
                      visualDensity: VisualDensity.compact,
                      onPressed: _pickManualDate,
                      icon: Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),

              if (_statusMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: primaryAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _statusMessage!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: primaryAccent,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // ---------------------------------------------------------------
              // Section 1: Inject Worry Journal Entry
              // ---------------------------------------------------------------
              Text(
                '1. Inject Worry Journal Entry',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: sectionSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Anxiety Before',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                        ),
                        Text(
                          '$_anxietyBefore / 10',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: primaryAccent,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _anxietyBefore.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      onChanged: (v) =>
                          setState(() => _anxietyBefore = v.round()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Anxiety After',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                        ),
                        Text(
                          '$_anxietyAfter / 10',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: primaryAccent,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _anxietyAfter.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      onChanged: (v) =>
                          setState(() => _anxietyAfter = v.round()),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _triggerController,
                      decoration: const InputDecoration(
                        labelText: 'Trigger',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _worryController,
                      decoration: const InputDecoration(
                        labelText: 'Anxious Thought',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _injectJournalEntry(journalProvider),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Journal Entry'),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ---------------------------------------------------------------
              // Section 2: Simulate Healing Mode & Usage
              // ---------------------------------------------------------------
              Text(
                '2. Simulate Healing Mode & Usage',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: sectionSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Mock Photos Used',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                        ),
                        Text(
                          '$_mockPhotosUsed',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: primaryAccent,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _mockPhotosUsed.toDouble(),
                      min: 0,
                      max: 10,
                      divisions: 10,
                      onChanged: (v) =>
                          setState(() => _mockPhotosUsed = v.round()),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Simulate Quota Reset on this date',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                        ),
                        Switch(
                          value: _simulateQuotaReset,
                          onChanged: (value) {
                            setState(() => _simulateQuotaReset = value);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () =>
                                _applyHealingSimulation(healingProvider),
                            child: const Text('Apply Healing Simulation'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Refresh Providers',
                          onPressed: () => _refreshProviders(
                            healingProvider,
                            journalProvider,
                          ),
                          icon: Icon(
                            Icons.refresh_rounded,
                            color: primaryAccent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: destructiveColor),
          onPressed: () => _clearJournalEntries(journalProvider),
          icon: const Icon(Icons.delete_outline_rounded, size: 18),
          label: const Text('Clear Journal Entries'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
