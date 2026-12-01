import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/database_helper.dart';
import '../models/class_item.dart';
import '../models/class_status.dart';
import '../theme/compose_colors.dart';
import '../services/reminder_service.dart';
import '../utils/schedule_rules.dart';
import '../widgets/app_notification.dart';
import '../widgets/edit_class_time_picker_sheet.dart';

/// Screen matching edit-class-v2.html for adding or editing a class.
class EditClassScreen extends StatefulWidget {
  final ClassItem? classItem;
  final int? initialDay;
  final bool returnDraft;
  final Future<bool> Function(ClassItem item)? onSave;
  final Future<bool> Function(ClassItem item)? onDelete;

  const EditClassScreen({
    super.key,
    this.classItem,
    this.initialDay,
    this.returnDraft = false,
    this.onSave,
    this.onDelete,
  });

  @override
  State<EditClassScreen> createState() => _EditClassScreenState();
}

class _EditClassScreenState extends State<EditClassScreen> {
  late final TextEditingController _subjectController;
  late final TextEditingController _roomController;
  late final TextEditingController _professorController;

  late final FocusNode _subjectFocusNode;
  late final FocusNode _roomFocusNode;
  late final FocusNode _professorFocusNode;

  int? _selectedDay; // 1 = Monday ... 7 = Sunday
  late int _startMinutes;
  late int _endMinutes;

  String? _subjectError;
  String? _roomError;
  String? _professorError;
  String? _dayError;
  String? _timeError;

  bool _deleteArmed = false;
  Timer? _deleteTimer;
  bool _isSaving = false;
  bool _isDeleting = false;
  // False when the last delete could not refresh reminders.
  bool _remindersUpdated = true;

  ClassItem? _baselineClass;

  bool get _isEditing => widget.classItem != null;

  static const List<String> _dayShortNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  void initState() {
    super.initState();
    final item = widget.classItem;
    _baselineClass = item;

    _subjectController = TextEditingController(text: item?.subject ?? '');
    _roomController = TextEditingController(text: item?.room ?? '');
    _professorController = TextEditingController(
      text: item == null || item.professor == unspecifiedProfessor
          ? ''
          : item.professor,
    );

    _subjectFocusNode = FocusNode()..addListener(() => setState(() {}));
    _roomFocusNode = FocusNode()..addListener(() => setState(() {}));
    _professorFocusNode = FocusNode()..addListener(() => setState(() {}));

    _selectedDay =
        item?.day ??
        (widget.initialDay ?? DateTime.now().weekday).clamp(1, 7).toInt();
    _startMinutes = item?.startMinutes ?? (8 * 60); // 8:00 AM
    _endMinutes = item?.endMinutes ?? (9 * 60 + 30); // 9:30 AM
  }

  @override
  void dispose() {
    _deleteTimer?.cancel();
    _subjectController.dispose();
    _roomController.dispose();
    _professorController.dispose();
    _subjectFocusNode.dispose();
    _roomFocusNode.dispose();
    _professorFocusNode.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges {
    if (_isEditing) {
      final base = _baselineClass!;
      final prof = base.professor == unspecifiedProfessor ? '' : base.professor;
      return _subjectController.text != base.subject ||
          _roomController.text != base.room ||
          _professorController.text != prof ||
          _selectedDay != base.day ||
          _startMinutes != base.startMinutes ||
          _endMinutes != base.endMinutes;
    } else {
      final defaultDay = (widget.initialDay ?? DateTime.now().weekday)
          .clamp(1, 7)
          .toInt();
      return _subjectController.text.trim().isNotEmpty ||
          _roomController.text.trim().isNotEmpty ||
          _professorController.text.trim().isNotEmpty ||
          _selectedDay != defaultDay ||
          _startMinutes != (8 * 60) ||
          _endMinutes != (9 * 60 + 30);
    }
  }

  Future<bool> _confirmDiscardChanges() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ComposeColors.of(context).surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Discard changes?',
          key: const Key('discard_dialog_title'),
          style: TextStyle(
            color: ComposeColors.of(context).onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'You have unsaved changes. Are you sure you want to discard them?',
          style: TextStyle(color: ComposeColors.of(context).muted),
        ),
        actions: [
          TextButton(
            key: const Key('discard_dialog_cancel_button'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Keep editing',
              style: TextStyle(color: ComposeColors.of(context).onSurface),
            ),
          ),
          TextButton(
            key: const Key('discard_dialog_confirm_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Discard',
              style: TextStyle(color: ComposeColors.of(context).error),
            ),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  Future<void> _handleBack() async {
    if (_hasUnsavedChanges) {
      final discard = await _confirmDiscardChanges();
      if (!mounted) return;
      if (discard) {
        Navigator.of(context).pop();
      }
    } else {
      Navigator.of(context).pop();
    }
  }

  void _onDeleteTap() {
    if (_isDeleting || _isSaving || widget.classItem == null) return;

    if (!_deleteArmed) {
      // Arming a destructive action gets a warning-level tick.
      HapticFeedback.mediumImpact();
      setState(() => _deleteArmed = true);
      _deleteTimer?.cancel();
      _deleteTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() => _deleteArmed = false);
        }
      });
    } else {
      _deleteTimer?.cancel();
      setState(() => _deleteArmed = false);
      HapticFeedback.heavyImpact();
      _executeDelete();
    }
  }

  Future<void> _executeDelete() async {
    final item = widget.classItem;
    if (item == null) return;

    setState(() => _isDeleting = true);
    try {
      final success = widget.onDelete != null
          ? await widget.onDelete!(item)
          : await _defaultDelete(item);
      if (!mounted) return;
      if (success) {
        showAppNotification(
          context,
          _remindersUpdated
              ? 'Class deleted'
              : 'Class deleted, but reminders could not be updated.',
          kind: _remindersUpdated
              ? AppNotificationKind.info
              : AppNotificationKind.warning,
        );
        Navigator.of(context).pop(true);
      } else {
        setState(() => _isDeleting = false);
        showAppNotification(
          context,
          'Could not delete class. Please try again.',
          kind: AppNotificationKind.error,
        );
      }
    } catch (e) {
      if (!mounted) return;
      debugPrint('Delete class failed: $e');
      setState(() => _isDeleting = false);
      showAppNotification(
        context,
        "Couldn't delete the class. Please try again.",
        kind: AppNotificationKind.error,
      );
    }
  }

  /// Refreshes reminders after a save or delete. Returns false if that failed,
  /// so the caller can tell the user their reminders may be out of date.
  Future<bool> _syncReminders() async {
    try {
      await ReminderService.instance.sync();
      return true;
    } catch (e) {
      debugPrint('Reminder sync failed: $e');
      return false;
    }
  }

  Future<bool> _defaultDelete(ClassItem item) async {
    _remindersUpdated = true;
    final id = item.id;
    if (id == null) return false;
    final deleted = await DatabaseHelper.instance.delete(id);
    if (deleted > 0) {
      _remindersUpdated = await _syncReminders();
      return true;
    }
    return false;
  }

  Future<void> _onSave() async {
    if (_isSaving || _isDeleting) return;

    bool valid = true;
    FocusNode? firstInvalid;

    final subjectTrimmed = _subjectController.text.trim();
    if (subjectTrimmed.length < 2) {
      valid = false;
      _subjectError = subjectTrimmed.isEmpty
          ? 'Enter a subject.'
          : 'Subject must be at least 2 characters.';
      firstInvalid ??= _subjectFocusNode;
    } else {
      _subjectError = null;
    }

    final roomTrimmed = _roomController.text.trim();
    if (roomTrimmed.isEmpty) {
      valid = false;
      _roomError = 'Enter a room.';
      firstInvalid ??= _roomFocusNode;
    } else {
      _roomError = null;
    }

    // Matches the database rule: a professor entry shorter than two
    // characters cannot be saved, so catch it here instead of letting the
    // insert throw a raw error later.
    final profTrimmed = _professorController.text.trim();
    if (profTrimmed.length == 1) {
      valid = false;
      _professorError = 'Enter at least 2 characters, or leave it empty.';
    } else {
      _professorError = null;
    }

    if (_selectedDay == null) {
      valid = false;
      _dayError = 'Choose at least one day.';
    } else {
      _dayError = null;
    }

    if (_endMinutes <= _startMinutes) {
      valid = false;
      _timeError = 'End time must be after the start time.';
    } else {
      _timeError = null;
    }

    setState(() {});

    if (!valid) {
      firstInvalid?.requestFocus();
      return;
    }

    final itemToSave = ClassItem(
      id: widget.classItem?.id,
      subject: subjectTrimmed,
      room: roomTrimmed,
      professor: profTrimmed.isEmpty ? unspecifiedProfessor : profTrimmed,
      day: _selectedDay!,
      startMinutes: _startMinutes,
      endMinutes: _endMinutes,
    );

    if (widget.returnDraft) {
      Navigator.pop(context, itemToSave);
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (widget.onSave != null) {
        final success = await widget.onSave!(itemToSave);
        if (!mounted) return;
        setState(() => _isSaving = false);
        if (success) {
          _baselineClass = itemToSave;
          HapticFeedback.lightImpact();
          showAppNotification(
            context,
            _isEditing ? 'Class updated.' : 'Class added.',
            kind: AppNotificationKind.success,
          );
          Navigator.of(context).pop(true);
        }
        return;
      }

      // Check for overlap on the same day
      final sameDay = await DatabaseHelper.instance.getByDay(_selectedDay!);
      final overlap = findOverlappingClass(
        sameDay,
        day: _selectedDay!,
        startMinutes: _startMinutes,
        endMinutes: _endMinutes,
        excludeId: widget.classItem?.id,
      );
      if (overlap != null) {
        if (!mounted) return;
        setState(() {
          _timeError =
              'Overlaps with ${overlap.subject} (${overlap.timeRange})';
          _isSaving = false;
        });
        return;
      }

      if (_isEditing) {
        final changed = await DatabaseHelper.instance.update(itemToSave);
        if (!mounted) return;
        setState(() => _isSaving = false);
        if (changed > 0) {
          // A weekday change leaves future marks on the old day with nothing to
          // apply to, so remove them. Past marks are kept as history.
          final classId = itemToSave.id;
          final previousDay = widget.classItem?.day;
          if (classId != null &&
              previousDay != null &&
              previousDay != itemToSave.day) {
            await DatabaseHelper.instance.deleteStatusesFrom(
              classId,
              dateKey(DateTime.now()),
            );
          }
          final remindersUpdated = await _syncReminders();
          if (!mounted) return;
          _baselineClass = itemToSave;
          showAppNotification(
            context,
            remindersUpdated
                ? 'Class updated.'
                : 'Class updated, but reminders could not be updated.',
            kind: remindersUpdated
                ? AppNotificationKind.success
                : AppNotificationKind.warning,
          );
          Navigator.of(context).pop(true);
        } else {
          // The row is gone, so there is nothing to update. Say so instead of
          // leaving the screen silently idle.
          showAppNotification(
            context,
            'This class no longer exists, so it could not be updated.',
            kind: AppNotificationKind.error,
          );
        }
      } else {
        await DatabaseHelper.instance.insert(itemToSave);
        final remindersUpdated = await _syncReminders();
        if (!mounted) return;
        setState(() => _isSaving = false);
        HapticFeedback.lightImpact();
        showAppNotification(
          context,
          remindersUpdated
              ? 'Class added.'
              : 'Class added, but reminders could not be updated.',
          kind: remindersUpdated
              ? AppNotificationKind.success
              : AppNotificationKind.warning,
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      debugPrint('Save class failed: $e');
      setState(() => _isSaving = false);
      showAppNotification(
        context,
        "Couldn't save the class. Check the details and try again.",
        kind: AppNotificationKind.error,
      );
    }
  }

  Future<void> _openTimePicker({required bool isStart}) async {
    final title = isStart ? 'Start time' : 'End time';
    final initialMinutes = isStart ? _startMinutes : _endMinutes;

    final result = await showEditClassTimePickerSheet(
      context: context,
      title: title,
      initialMinutes: initialMinutes,
      isStart: isStart,
      currentStartMinutes: isStart ? null : _startMinutes,
      currentEndMinutes: isStart ? _endMinutes : null,
      previousDuration: _endMinutes - _startMinutes,
    );

    if (result != null && mounted) {
      setState(() {
        if (isStart) {
          _startMinutes = result.minutes;
          if (result.adjustedEndMinutes != null) {
            _endMinutes = result.adjustedEndMinutes!;
          }
        } else {
          _endMinutes = result.minutes;
        }
        if (_endMinutes > _startMinutes) {
          _timeError = null;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final discard = await _confirmDiscardChanges();
        if (discard && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        // Match the status bar icons to the editor surface, which now
        // follows the app theme (light icons on dark, dark icons on light).
        value: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: ComposeColors.of(context).background,
          body: SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Cancel and go back',
                        excludeSemantics: true,
                        child: InkWell(
                          key: const Key('edit_class_back_button'),
                          borderRadius: BorderRadius.circular(24),
                          onTap: _handleBack,
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Icon(
                                Icons.arrow_back,
                                size: 24,
                                color: ComposeColors.of(context).onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isEditing ? 'Edit class' : 'Add class',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: ComposeColors.of(context).onSurface,
                        ),
                      ),
                    ],
                  ),
                ),

                // Scrollable content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Hint text
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 16),
                          child: Text(
                            'Fields marked * are required.',
                            style: TextStyle(
                              fontSize: 14,
                              color: ComposeColors.of(context).muted,
                            ),
                          ),
                        ),

                        // Section "Class"
                        _buildClassSection(),

                        const SizedBox(height: 16),

                        // Section "Weekly meeting time"
                        _buildScheduleSection(),

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                // Actions row pinned at the bottom: Delete on left, Save class on right
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: _buildActionsRow(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClassSection() {
    return Container(
      decoration: BoxDecoration(
        color: ComposeColors.of(context).surface,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Class',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: ComposeColors.of(context).muted,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 16),

          // Subject field
          _buildFieldLabel(label: 'Subject', isRequired: true),
          const SizedBox(height: 8),
          Semantics(
            label: 'Subject, required',
            child: TextField(
              key: const Key('edit_class_subject_field'),
              controller: _subjectController,
              focusNode: _subjectFocusNode,
              textInputAction: TextInputAction.next,
              style: TextStyle(
                fontSize: 16,
                color: ComposeColors.of(context).onSurface,
              ),
              decoration: _inputDecoration(
                isFocused: _subjectFocusNode.hasFocus,
                hasError: _subjectError != null,
              ),
              onChanged: (_) {
                if (_subjectError != null) {
                  setState(() => _subjectError = null);
                }
              },
            ),
          ),
          if (_subjectError != null) ...[
            const SizedBox(height: 4),
            Text(
              _subjectError!,
              key: const Key('edit_class_subject_error'),
              style: TextStyle(color: ComposeColors.of(context).error, fontSize: 13),
            ),
          ],

          const SizedBox(height: 16),

          // Two column row: Room and Professor
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Room (required)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel(label: 'Room', isRequired: true),
                    const SizedBox(height: 8),
                    Semantics(
                      label: 'Room, required',
                      child: TextField(
                        key: const Key('edit_class_room_field'),
                        controller: _roomController,
                        focusNode: _roomFocusNode,
                        textInputAction: TextInputAction.next,
                        style: TextStyle(
                          fontSize: 16,
                          color: ComposeColors.of(context).onSurface,
                        ),
                        decoration: _inputDecoration(
                          isFocused: _roomFocusNode.hasFocus,
                          hasError: _roomError != null,
                        ),
                        onChanged: (_) {
                          if (_roomError != null) {
                            setState(() => _roomError = null);
                          }
                        },
                      ),
                    ),
                    if (_roomError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _roomError!,
                        key: const Key('edit_class_room_error'),
                        style: TextStyle(
                          color: ComposeColors.of(context).error,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Professor (optional)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel(label: 'Professor', isRequired: false),
                    const SizedBox(height: 8),
                    Semantics(
                      label: 'Professor, optional',
                      child: TextField(
                        key: const Key('edit_class_professor_field'),
                        controller: _professorController,
                        focusNode: _professorFocusNode,
                        textInputAction: TextInputAction.done,
                        style: TextStyle(
                          fontSize: 16,
                          color: ComposeColors.of(context).onSurface,
                        ),
                        decoration: _inputDecoration(
                          isFocused: _professorFocusNode.hasFocus,
                          hasError: _professorError != null,
                          hintText: 'Optional',
                        ),
                        onChanged: (_) {
                          if (_professorError != null) {
                            setState(() => _professorError = null);
                          }
                        },
                      ),
                    ),
                    if (_professorError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _professorError!,
                        key: const Key('edit_class_professor_error'),
                        style: TextStyle(
                          color: ComposeColors.of(context).error,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleSection() {
    return Container(
      decoration: BoxDecoration(
        color: ComposeColors.of(context).surface,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly meeting time',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: ComposeColors.of(context).muted,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 16),

          // Day chips: 7 days in one row, equal width
          Row(
            children: List.generate(7, (index) {
              final dayIndex = index + 1;
              final isSelected = _selectedDay == dayIndex;
              final shortName = _dayShortNames[index];
              final fullName = dayNames[index];

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: index == 0 ? 0 : 3,
                    right: index == 6 ? 0 : 3,
                  ),
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: fullName,
                    excludeSemantics: true,
                    child: InkWell(
                      key: Key('edit_class_day_chip_$shortName'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        setState(() {
                          _selectedDay = dayIndex;
                          _dayError = null;
                        });
                      },
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ComposeColors.of(context).onSurface
                              : ComposeColors.of(context).field,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          shortName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isSelected
                                ? ComposeColors.of(context).background
                                : ComposeColors.of(context).muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),

          if (_dayError != null) ...[
            const SizedBox(height: 8),
            Text(
              _dayError!,
              key: const Key('edit_class_day_error'),
              style: TextStyle(color: ComposeColors.of(context).error, fontSize: 13),
            ),
          ],

          const SizedBox(height: 16),

          // Two time tiles: Starts and Ends
          Row(
            children: [
              Expanded(
                child: _buildTimeTile(
                  key: const Key('edit_class_start_tile'),
                  label: 'Starts',
                  minutes: _startMinutes,
                  isStart: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTimeTile(
                  key: const Key('edit_class_end_tile'),
                  label: 'Ends',
                  minutes: _endMinutes,
                  isStart: false,
                ),
              ),
            ],
          ),

          if (_timeError != null) ...[
            const SizedBox(height: 8),
            Text(
              _timeError!,
              key: const Key('edit_class_time_error'),
              style: TextStyle(color: ComposeColors.of(context).error, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimeTile({
    required Key key,
    required String label,
    required int minutes,
    required bool isStart,
  }) {
    final timeStr = formatMinutes(minutes);

    return Semantics(
      button: true,
      label: '$label at $timeStr. Tap to edit $label time.',
      excludeSemantics: true,
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openTimePicker(isStart: isStart),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: ComposeColors.of(context).field,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      color: ComposeColors.of(context).muted,
                    ),
                  ),
                  Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: ComposeColors.of(context).muted,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                timeStr,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: ComposeColors.of(context).onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionsRow() {
    final saveLabel = widget.returnDraft
        ? (_isEditing ? 'Save changes' : 'Add to review list')
        : 'Save class';

    if (!_isEditing || widget.returnDraft) {
      // Add mode, or a scanned draft being reviewed: only the save button.
      // Drafts are deleted from the import review card, not from this screen.
      return Semantics(
        button: true,
        label: saveLabel,
        excludeSemantics: true,
        child: SizedBox(
          height: 48,
          width: double.infinity,
          child: ElevatedButton.icon(
            key: const Key('edit_class_save_button'),
            onPressed: _isSaving || _isDeleting ? null : _onSave,
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.black54,
                    ),
                  )
                : const Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: Colors.black,
                  ),
            label: Text(
              _isSaving ? 'Saving…' : saveLabel,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ),
      );
    }

    // Edit mode: Delete on left (flex 1), Save on right (flex 2)
    return Row(
      children: [
        // Delete button on the left (flex 1)
        Expanded(
          flex: 1,
          child: Semantics(
            button: true,
            label: _deleteArmed ? 'Tap to confirm deletion' : 'Delete class',
            excludeSemantics: true,
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                key: const Key('edit_class_delete_button'),
                onPressed: _isDeleting || _isSaving ? null : _onDeleteTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _deleteArmed
                      ? ComposeColors.of(context).dangerArmed
                      : ComposeColors.of(context).danger,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                // The button is the narrow third of the row. Scale the whole
                // row down instead of letting "Tap to confirm" wrap or drift
                // off-center when the delete icon disappears on arming.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isDeleting) ...[
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ] else if (!_deleteArmed) ...[
                        const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        _isDeleting
                            ? 'Deleting…'
                            : _deleteArmed
                            ? 'Tap to confirm'
                            : 'Delete',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: _deleteArmed ? 14 : 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 8),

        // Save class button on the right (flex 2)
        Expanded(
          flex: 2,
          child: Semantics(
            button: true,
            label: saveLabel,
            excludeSemantics: true,
            child: SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                key: const Key('edit_class_save_button'),
                onPressed: _isSaving || _isDeleting ? null : _onSave,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.black54,
                        ),
                      )
                    : const Icon(
                        Icons.check_rounded,
                        size: 20,
                        color: Colors.black,
                      ),
                label: Text(
                  _isSaving ? 'Saving…' : saveLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel({required String label, required bool isRequired}) {
    return RichText(
      text: TextSpan(
        text: label,
        style: TextStyle(fontSize: 13, color: ComposeColors.of(context).muted),
        children: [
          if (isRequired)
            TextSpan(
              text: '*',
              style: TextStyle(
                color: ComposeColors.of(context).error,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required bool isFocused,
    bool hasError = false,
    String? hintText,
  }) {
    final bgColor = hasError
        ? ComposeColors.of(context).errorContainer
        : (isFocused ? ComposeColors.of(context).fieldFocused : ComposeColors.of(context).field);

    return InputDecoration(
      filled: true,
      fillColor: bgColor,
      hintText: hintText,
      hintStyle: TextStyle(color: ComposeColors.of(context).hint, fontSize: 16),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
    );
  }
}
