// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/data/enums.dart';
import 'package:timeshare/data/models/event/event.dart';
import 'package:timeshare/data/models/event/event_recurrence.dart';
import 'package:timeshare/ui/core/widgets/event_color_selector.dart';
import 'package:timeshare/ui/core/widgets/event_shape_selector.dart';

/// The user-entered values of an [EventForm], independent of identity fields
/// (id, calendarId, version). Create flows build a new [Event] from these;
/// edit flows apply them via `copyWith`.
class EventFormValues {
  final String name;
  final DateTime time;
  final Color color;
  final EventShape shape;
  final EventRecurrence recurrence;
  final DateTime? recurrenceEndDate;

  const EventFormValues({
    required this.name,
    required this.time,
    required this.color,
    required this.shape,
    required this.recurrence,
    required this.recurrenceEndDate,
  });
}

/// Shared event create/edit form: name, date, time, recurrence (+ end date),
/// shape, and color. Used by both the create and edit dialogs, which keep
/// their own surrounding chrome (header, action buttons) and read the current
/// values via a [GlobalKey] to [EventFormState.currentValues].
class EventForm extends StatefulWidget {
  /// Existing event to seed the fields from (edit mode), or null (create mode).
  final Event? initialEvent;

  /// Whether the date picker may select dates before today (edit mode).
  final bool allowPastDates;

  /// Called whenever form validity changes (name present and date chosen).
  final ValueChanged<bool> onValidityChanged;

  const EventForm({
    super.key,
    this.initialEvent,
    this.allowPastDates = false,
    required this.onValidityChanged,
  });

  @override
  State<EventForm> createState() => EventFormState();
}

class EventFormState extends State<EventForm> {
  late EventShape _selectedShape;
  late Color _selectedColor;
  late EventRecurrence _selectedRecurrence;
  DateTime? _recurrenceEndDate;
  bool _repeatIndefinitely = false;

  late final TextEditingController _eventNameController;
  late final TextEditingController _dateController;
  late final TextEditingController _timeController;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    final event = widget.initialEvent;

    _eventNameController = TextEditingController(text: event?.name ?? '');
    _selectedDate = normalizeDate(event?.time ?? DateTime.now());
    _selectedTime = TimeOfDay.fromDateTime(event?.time ?? DateTime.now());
    _selectedShape = event?.shape ?? EventShape.circle;
    _selectedColor = event?.color ?? Colors.black;
    _selectedRecurrence = event?.recurrence ?? EventRecurrence.none;
    _recurrenceEndDate = event?.recurrenceEndDate;
    _repeatIndefinitely = _isIndefinite(_recurrenceEndDate);

    _dateController = TextEditingController(
      text: DateFormat.yMMMd().format(_selectedDate!),
    );
    _timeController = TextEditingController();

    // Time formatting needs a BuildContext; do it after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timeController.text = _selectedTime!.format(context);
      widget.onValidityChanged(_isValid);
    });
  }

  @override
  void dispose() {
    _eventNameController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  bool get _isValid =>
      _selectedDate != null && _eventNameController.text.trim().isNotEmpty;

  void _notifyValidity() => widget.onValidityChanged(_isValid);

  bool _isIndefinite(DateTime? date) {
    if (date == null) return false;
    final indefinite = DateConstants.indefiniteRecurrenceDate;
    return date.year == indefinite.year &&
        date.month == indefinite.month &&
        date.day == indefinite.day;
  }

  /// Assembles the current field values into an [EventFormValues].
  EventFormValues currentValues() {
    final date = _selectedDate!;
    final time = _selectedTime;
    final dateTime = time != null
        ? DateTime(date.year, date.month, date.day, time.hour, time.minute)
        : date;

    DateTime? endDate;
    if (_selectedRecurrence != EventRecurrence.none) {
      endDate = _repeatIndefinitely
          ? DateConstants.indefiniteRecurrenceDate
          : _recurrenceEndDate;
    }

    return EventFormValues(
      name: _eventNameController.text.trim(),
      time: dateTime,
      color: _selectedColor,
      shape: _selectedShape,
      recurrence: _selectedRecurrence,
      recurrenceEndDate: endDate,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: widget.allowPastDates
          ? DateTime(DateConstants.datePickerMinYear)
          : DateTime.now(),
      lastDate: DateTime(DateConstants.datePickerMaxYear),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = normalizeDate(picked);
        _dateController.text = DateFormat.yMMMd().format(_selectedDate!);
      });
      _notifyValidity();
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _timeController.text = picked.format(context);
      });
    }
  }

  Future<void> _pickRecurrenceEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _recurrenceEndDate ??
          _selectedDate?.add(AppDurations.defaultRecurrenceOffset) ??
          DateTime.now().add(AppDurations.defaultRecurrenceOffset),
      firstDate: _selectedDate ?? DateTime.now(),
      lastDate: DateTime(DateConstants.datePickerMaxYear),
    );
    if (picked != null) {
      setState(() {
        _recurrenceEndDate = normalizeDate(picked);
        _repeatIndefinitely = false;
      });
    }
  }

  String _recurrenceToLabel(EventRecurrence recurrence) {
    switch (recurrence) {
      case EventRecurrence.none:
        return 'Does not repeat';
      case EventRecurrence.daily:
        return 'Daily';
      case EventRecurrence.weekly:
        return 'Weekly';
      case EventRecurrence.monthly:
        return 'Monthly';
      case EventRecurrence.yearly:
        return 'Yearly';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Event name field
        TextField(
          decoration: const InputDecoration(
            labelText: 'Event Name',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.event),
          ),
          controller: _eventNameController,
          onChanged: (_) => _notifyValidity(),
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 16),

        // Date and Time row
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _dateController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Date',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _timeController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Time',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.access_time),
                ),
                onTap: _pickTime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Recurrence dropdown
        DropdownMenu<EventRecurrence>(
          initialSelection: _selectedRecurrence,
          expandedInsets: EdgeInsets.zero,
          leadingIcon: const Icon(Icons.repeat),
          label: const Text('Repeat'),
          dropdownMenuEntries: EventRecurrence.values.map((recurrence) {
            return DropdownMenuEntry(
              value: recurrence,
              label: _recurrenceToLabel(recurrence),
            );
          }).toList(),
          onSelected: (value) {
            setState(() {
              _selectedRecurrence = value ?? EventRecurrence.none;
              if (_selectedRecurrence == EventRecurrence.none) {
                _recurrenceEndDate = null;
                _repeatIndefinitely = false;
              }
            });
          },
        ),

        // Recurrence end date (only when recurrence is set)
        if (_selectedRecurrence != EventRecurrence.none) ...[
          const SizedBox(height: 12),
          CheckboxListTile(
            title: const Text('Repeat indefinitely'),
            value: _repeatIndefinitely,
            onChanged: (value) {
              setState(() {
                _repeatIndefinitely = value ?? false;
                if (_repeatIndefinitely) {
                  _recurrenceEndDate = null;
                }
              });
            },
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (!_repeatIndefinitely) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickRecurrenceEndDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'End Date',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.event_busy),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _recurrenceEndDate != null
                          ? DateFormat.yMMMd().format(_recurrenceEndDate!)
                          : 'No end date',
                      style: TextStyle(
                        color: _recurrenceEndDate != null
                            ? null
                            : Theme.of(context).hintColor,
                      ),
                    ),
                    if (_recurrenceEndDate != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          setState(() => _recurrenceEndDate = null);
                        },
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
        const SizedBox(height: 16),

        // Shape selector
        EventShapeSelector(
          selectedShape: _selectedShape,
          onShapeSelected: (shape) => setState(() => _selectedShape = shape),
        ),
        const SizedBox(height: 16),

        // Color selector
        EventColorSelector(
          selectedColor: _selectedColor,
          onColorSelected: (color) => setState(() => _selectedColor = color),
        ),
      ],
    );
  }
}
