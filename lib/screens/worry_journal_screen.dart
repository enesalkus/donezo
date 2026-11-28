import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../constants/app_constants.dart';
import '../models/journal_entry.dart';
import '../providers/journal_provider.dart';

/// CBT Worry Journal screen where users can put anxious thoughts into words,
/// challenge them with realistic reframes, and optionally save entries to
/// observe anxiety shifts over time.
class WorryJournalScreen extends StatelessWidget {
  const WorryJournalScreen({super.key});

  void _openNewEntryFlow(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const _NewJournalEntryScreen(),
      ),
    );
  }

  void _showEntryDetailSheet(
    BuildContext context,
    JournalProvider journalProvider,
    JournalEntry entry,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final isDark = theme.brightness == Brightness.dark;
        final surface =
            isDark ? AppConstants.darkSurface : AppConstants.lightSurface;
        final secondarySurface = isDark
            ? AppConstants.darkSurfaceSecondary
            : AppConstants.lightSurfaceSecondary;
        final border =
            isDark ? AppConstants.darkBorder : AppConstants.lightBorder;
        final primaryText = isDark
            ? AppConstants.darkTextPrimary
            : AppConstants.lightTextPrimary;
        final secondaryText = isDark
            ? AppConstants.darkTextSecondary
            : AppConstants.lightTextSecondary;
        final deleteColor = isDark
            ? AppConstants.sosDarkBackground
            : AppConstants.sosLightBackground;

        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: Border(
                  top: BorderSide(color: border, width: 1.2),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Reflection Detail',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: primaryText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('MMM d, yyyy • hh:mm a')
                                    .format(entry.createdAt),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _AnxietyShiftBadge(
                          before: entry.anxietyBefore,
                          after: entry.anxietyAfter,
                        ),
                        IconButton(
                          tooltip: 'Close',
                          icon: Icon(Icons.close_rounded, color: secondaryText),
                          onPressed: () => Navigator.of(sheetContext).pop(),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: border),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(20),
                      children: [
                        _DetailSection(
                          label: 'Trigger',
                          content: entry.trigger,
                          icon: Icons.bolt_rounded,
                          backgroundColor: secondarySurface,
                          borderColor: border,
                          primaryText: primaryText,
                          secondaryText: secondaryText,
                        ),
                        const SizedBox(height: 14),
                        _DetailSection(
                          label: 'Anxious Thought',
                          content: entry.worry,
                          icon: Icons.cloud_outlined,
                          backgroundColor: secondarySurface,
                          borderColor: border,
                          primaryText: primaryText,
                          secondaryText: secondaryText,
                        ),
                        const SizedBox(height: 14),
                        _DetailSection(
                          label: 'Realistic Reframe',
                          content: entry.reframe,
                          icon: Icons.spa_outlined,
                          backgroundColor: isDark
                              ? AppConstants.darkCompletedCard
                              : AppConstants.lightCompletedCard,
                          borderColor: isDark
                              ? AppConstants.accentMint.withValues(alpha: 0.5)
                              : AppConstants.softSage,
                          primaryText: primaryText,
                          secondaryText: isDark
                              ? AppConstants.accentMint
                              : AppConstants.primaryTeal,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                    child: Row(
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: deleteColor,
                            side: BorderSide(color: deleteColor),
                          ),
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            journalProvider.deleteEntry(entry.id);
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Journal entry deleted.'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                          },
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                          label: const Text('Delete'),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final journalProvider = Provider.of<JournalProvider>(context);
    final entries = journalProvider.entries;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Worry Journal'),
      ),
      body: SafeArea(
        child: entries.isEmpty
            ? _EmptyJournalView(
                onStartReflection: () => _openNewEntryFlow(context),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                physics: const BouncingScrollPhysics(),
                itemCount: entries.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return _JournalEntryCard(
                    entry: entry,
                    isDark: isDark,
                    onTap: () => _showEntryDetailSheet(
                      context,
                      journalProvider,
                      entry,
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: entries.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openNewEntryFlow(context),
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text(
                'New Reflection',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
    );
  }
}

class _EmptyJournalView extends StatelessWidget {
  final VoidCallback onStartReflection;

  const _EmptyJournalView({required this.onStartReflection});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryAccent =
        isDark ? AppConstants.accentMint : AppConstants.primaryTeal;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? AppConstants.darkSurfaceSecondary
                    : AppConstants.pastelTeal.withValues(alpha: 0.65),
              ),
              child: Icon(
                Icons.menu_book_outlined,
                size: 46,
                color: primaryAccent,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Put Worries in Perspective',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppConstants.darkTextPrimary
                    : AppConstants.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Writing down anxious thoughts helps quiet the loop and lets you see them clearly. Start a calm reflection whenever you need to untangle a worry.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.5,
                color: isDark
                    ? AppConstants.darkTextSecondary
                    : AppConstants.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onStartReflection,
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('New Reflection'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JournalEntryCard extends StatelessWidget {
  final JournalEntry entry;
  final bool isDark;
  final VoidCallback onTap;

  const _JournalEntryCard({
    required this.entry,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface =
        isDark ? AppConstants.darkSurface : AppConstants.lightSurface;
    final border = isDark ? AppConstants.darkBorder : AppConstants.lightBorder;
    final primaryText =
        isDark ? AppConstants.darkTextPrimary : AppConstants.lightTextPrimary;
    final secondaryText = isDark
        ? AppConstants.darkTextSecondary
        : AppConstants.lightTextSecondary;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat('MMM d, yyyy • hh:mm a')
                            .format(entry.createdAt),
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondaryText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _AnxietyShiftBadge(
                      before: entry.anxietyBefore,
                      after: entry.anxietyAfter,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  entry.trigger,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  entry.reframe,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    height: 1.4,
                    color: secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnxietyShiftBadge extends StatelessWidget {
  final int before;
  final int after;

  const _AnxietyShiftBadge({
    required this.before,
    required this.after,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final improved = after < before;

    final badgeBg = improved
        ? (isDark
            ? AppConstants.accentMint.withValues(alpha: 0.18)
            : AppConstants.pastelTeal)
        : (isDark
            ? AppConstants.darkSurfaceSecondary
            : AppConstants.lightSurfaceSecondary);

    final badgeFg = improved
        ? (isDark ? AppConstants.accentMint : AppConstants.sereneGreen)
        : (isDark
            ? AppConstants.darkTextSecondary
            : AppConstants.lightTextSecondary);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (improved) ...[
            Icon(Icons.trending_down_rounded, size: 15, color: badgeFg),
            const SizedBox(width: 4),
          ],
          Text(
            '$before → $after',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: badgeFg,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String label;
  final String content;
  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color primaryText;
  final Color secondaryText;

  const _DetailSection({
    required this.label,
    required this.content,
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: secondaryText),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: secondaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.45,
              color: primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-page CBT reflection form with a compassionate zero-pressure banner,
/// anxiety before/after sliders, Save Entry, and Release Without Saving actions.
class _NewJournalEntryScreen extends StatefulWidget {
  const _NewJournalEntryScreen();

  @override
  State<_NewJournalEntryScreen> createState() => _NewJournalEntryScreenState();
}

class _NewJournalEntryScreenState extends State<_NewJournalEntryScreen> {
  final _triggerController = TextEditingController();
  final _worryController = TextEditingController();
  final _reframeController = TextEditingController();

  int _anxietyBefore = 6;
  int _anxietyAfter = 3;
  String? _validationError;

  @override
  void dispose() {
    _triggerController.dispose();
    _worryController.dispose();
    _reframeController.dispose();
    super.dispose();
  }

  void _handleSave() {
    final trigger = _triggerController.text.trim();
    final worry = _worryController.text.trim();
    final reframe = _reframeController.text.trim();

    if (trigger.isEmpty || worry.isEmpty || reframe.isEmpty) {
      setState(() {
        _validationError =
            'Please fill in the trigger, anxious thought, and realistic reframe to save—or tap "Release Without Saving" anytime.';
      });
      return;
    }

    Provider.of<JournalProvider>(context, listen: false).addEntry(
      trigger: trigger,
      worry: worry,
      reframe: reframe,
      anxietyBefore: _anxietyBefore,
      anxietyAfter: _anxietyAfter,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Reflection saved to your Worry Journal.'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  void _handleReleaseWithoutSaving() {
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Worry released—no need to hold onto it.'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  InputDecoration _fieldDecoration({
    required BuildContext context,
    required String hintText,
    required bool isDark,
  }) {
    final borderColor =
        isDark ? AppConstants.darkBorder : AppConstants.lightBorder;
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: isDark
            ? AppConstants.darkTextSecondary.withValues(alpha: 0.6)
            : AppConstants.lightTextSecondary.withValues(alpha: 0.6),
      ),
      filled: true,
      fillColor: isDark
          ? AppConstants.darkSurface
          : AppConstants.lightSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.primary,
          width: 1.8,
        ),
      ),
    );
  }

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Reflection'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Compassionate Zero-Pressure Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppConstants.darkCompletedCard
                      : AppConstants.pastelTeal.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? AppConstants.accentMint.withValues(alpha: 0.4)
                        : AppConstants.softSage,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.spa_outlined,
                      size: 20,
                      color: primaryAccent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "You don't have to save this entry—simply putting your worry into words helps you see it isn't as overwhelming as it feels. If you choose to save it, you can track your anxiety scores and spot patterns over time.",
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          height: 1.45,
                          color: primaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 1. Trigger
              Text(
                'Trigger',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _triggerController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: _fieldDecoration(
                  context: context,
                  hintText: 'What triggered your anxiety?',
                  isDark: isDark,
                ),
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
              ),
              const SizedBox(height: 16),

              // 2. Anxious Thought
              Text(
                'Anxious Thought',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _worryController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: _fieldDecoration(
                  context: context,
                  hintText: 'What is the anxious thought?',
                  isDark: isDark,
                ),
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
              ),
              const SizedBox(height: 18),

              // 3. Anxiety Level Before (1-10, default 6)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Anxiety Level Before',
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
                          : AppConstants.lightSurfaceSecondary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$_anxietyBefore / 10',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: primaryAccent,
                      ),
                    ),
                  ),
                ],
              ),
              Slider(
                value: _anxietyBefore.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: '$_anxietyBefore',
                onChanged: (value) {
                  setState(() => _anxietyBefore = value.round());
                },
              ),
              const SizedBox(height: 12),

              // 4. Realistic Reframe
              Text(
                'Realistic Reframe',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _reframeController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: _fieldDecoration(
                  context: context,
                  hintText: 'What is the realistic truth?',
                  isDark: isDark,
                ),
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
              ),
              const SizedBox(height: 18),

              // 5. Anxiety Level After (1-10, default 3)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Anxiety Level After',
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
                      '$_anxietyAfter / 10',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppConstants.accentMint
                            : AppConstants.sereneGreen,
                      ),
                    ),
                  ),
                ],
              ),
              Slider(
                value: _anxietyAfter.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: '$_anxietyAfter',
                onChanged: (value) {
                  setState(() => _anxietyAfter = value.round());
                },
              ),

              if (_validationError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _validationError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppConstants.sosDarkBackground
                        : AppConstants.sosLightBackground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],

              const SizedBox(height: 22),

              // Primary Action: Save Entry
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _handleSave,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Save Entry'),
                ),
              ),
              const SizedBox(height: 10),

              // Secondary Action: Release Without Saving
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: _handleReleaseWithoutSaving,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: secondaryText,
                    side: BorderSide(
                      color: isDark
                          ? AppConstants.darkBorder
                          : AppConstants.lightBorder,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Release Without Saving'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
