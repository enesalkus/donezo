import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// Modal dialog for adding a new home safety verification task.
class AddTaskDialog extends StatefulWidget {
  final bool initialIsVacation;
  final Function(String title, bool isVacation) onAdd;

  const AddTaskDialog({
    super.key,
    required this.initialIsVacation,
    required this.onAdd,
  });

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  late final TextEditingController _controller;
  late bool _isVacationItem;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _isVacationItem = widget.initialIsVacation;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final title = _controller.text.trim();
    if (title.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a task name.';
      });
      return;
    }

    widget.onAdd(title, _isVacationItem);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            Icons.add_task_rounded,
            color: theme.colorScheme.primary,
            size: 24,
          ),
          const SizedBox(width: 10),
          const Text('Add New Task'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What would you like to verify before leaving?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark
                    ? AppConstants.darkTextSecondary
                    : AppConstants.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'e.g., Turn off coffee maker',
                hintStyle: TextStyle(
                  color: isDark
                      ? AppConstants.darkTextSecondary.withValues(alpha: 0.5)
                      : AppConstants.lightTextSecondary.withValues(alpha: 0.5),
                ),
                errorText: _errorMessage,
                filled: true,
                fillColor: isDark
                    ? AppConstants.darkSurfaceSecondary
                    : AppConstants.lightSurfaceSecondary,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark
                        ? AppConstants.darkBorder
                        : AppConstants.lightBorder,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark
                        ? AppConstants.darkBorder
                        : AppConstants.lightBorder,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 1.8,
                  ),
                ),
              ),
              onSubmitted: (_) => _handleSubmit(),
              onChanged: (_) {
                if (_errorMessage != null) {
                  setState(() {
                    _errorMessage = null;
                  });
                }
              },
            ),
            const SizedBox(height: 20),
            Text(
              'Routine Category',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppConstants.darkTextSecondary
                    : AppConstants.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Daily Routine')),
                    selected: !_isVacationItem,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _isVacationItem = false);
                      }
                    },
                    selectedColor: isDark
                        ? AppConstants.accentMint.withValues(alpha: 0.25)
                        : AppConstants.pastelTeal,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Vacation Mode')),
                    selected: _isVacationItem,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _isVacationItem = true);
                      }
                    },
                    selectedColor: isDark
                        ? AppConstants.accentMint.withValues(alpha: 0.25)
                        : AppConstants.pastelTeal,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: _handleSubmit,
          child: const Text('Add Task'),
        ),
      ],
    );
  }
}
