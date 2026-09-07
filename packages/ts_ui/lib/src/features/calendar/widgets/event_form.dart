// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_state/ts_state.dart';
import '../../../core/widgets/event_color_selector.dart';
import '../../../core/widgets/event_duration_selector.dart';
import '../../../core/widgets/event_shape_selector.dart';

/// The user-entered values of an [EventForm], independent of identity fields
/// (id, calendarId, version). Create flows build a new [Event] from these;
/// edit flows apply them via `copyWith`.
class EventFormValues {
  final String name;

  /// The absolute instant the event starts, already converted out of
  /// [timeZone]. The user picks a wall-clock reading; this is what it means.
  final DateTime time;

  final Duration duration;

  /// IANA zone the wall-clock time was entered in.
  final String timeZone;

  final Color color;
  final EventShape shape;
  final EventRecurrence recurrence;
  final DateTime? recurrenceEndDate;

  const EventFormValues({
    required this.name,
    required this.time,
    required this.duration,
    required this.timeZone,
    required this.color,
    required this.shape,
    required this.recurrence,
    required this.recurrenceEndDate,
  });
}

/// Shared event create/edit form: name, date, time, duration, recurrence
/// (+ end date), shape, and color. Used by both the create and edit dialogs,
/// which keep their own surrounding chrome (header, action buttons) and read
/// the current values via a [GlobalKey] to [EventFormState.currentValues].
///
/// Date and time are entered as wall-clock readings in the event's time zone —
/// the user's default for a new event, the event's own zone when editing — and
/// converted to an absolute instant on the way out.
class EventForm extends ConsumerStatefulWidget {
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
  ConsumerState<EventForm> createState() => EventFormState();
}

class EventFormState extends ConsumerState<EventForm> {
  late EventShape _selectedShape;
  late Color _selectedColor;
  late Duration _selectedDuration;
  late String _timeZone;
  bool _isMultiDay = false;
  DateTime? _endDate;
  TimeOfDay? _endTime;
  late EventRecurrence _selectedRecurrence;
  DateTime? _recurrenceEndDate;
  bool _repeatIndefinitely = false;

  late final TextEditingController _eventNameController;
  late final TextEditingController _dateController;
  late final TextEditingController _timeController;
  late final TextEditingController _endDateController;
  late final TextEditingController _endTimeController;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    final event = widget.initialEvent;

    // An event keeps the zone it was authored in; a new one takes the user's
    // default. Editing an event never silently re-zones it.
    final defaultZone = ref.read(defaultTimeZoneProvider);
    _timeZone = event?.resolvedTimeZone(defaultZone) ?? defaultZone;

    // Seed the pickers with the wall-clock reading *in that zone*, not the
    // device's local time, so an event shows the time it was entered as.
    final seed = event != null
        ? TimeZones.toZone(event.time, _timeZone)
        : TimeZones.toZone(DateTime.now(), _timeZone);

    _eventNameController = TextEditingController(text: event?.name ?? '');
    _selectedDate = normalizeDate(seed);
    _selectedTime = TimeOfDay.fromDateTime(seed);
    _selectedDuration =
        event?.duration ?? DurationConstants.defaultEventDuration;

    // Seed the multi-day fields from the event's own span so editing a trip
    // reopens as a trip rather than collapsing to its first day.
    if (event != null && event.isMultiDay(_timeZone)) {
      final end = TimeZones.toZone(event.endTime, _timeZone);
      _isMultiDay = true;
      _endDate = DateTime.utc(end.year, end.month, end.day);
      _endTime = TimeOfDay.fromDateTime(end);
    }

    _selectedShape = event?.shape ?? EventShape.circle;
    _selectedColor = event?.color ?? Colors.black;
    _selectedRecurrence = event?.recurrence ?? EventRecurrence.none;
    _recurrenceEndDate = event?.recurrenceEndDate;
    _repeatIndefinitely = _isIndefinite(_recurrenceEndDate);

    _dateController = TextEditingController(
      text: DateFormat.yMMMd().format(_selectedDate!),
    );
    _timeController = TextEditingController();
    _endDateController = TextEditingController(
      text: _endDate != null ? DateFormat.yMMMd().format(_endDate!) : '',
    );
    _endTimeController = TextEditingController();

    // Time formatting needs a BuildContext; do it after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timeController.text = _selectedTime!.format(context);
      final endTime = _endTime;
      if (endTime != null) _endTimeController.text = endTime.format(context);
      widget.onValidityChanged(_isValid);
    });
  }

  @override
  void dispose() {
    _eventNameController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _endDateController.dispose();
    _endTimeController.dispose();
    super.dispose();
  }

  bool get _isValid =>
      _selectedDate != null &&
      _eventNameController.text.trim().isNotEmpty &&
      (!_isMultiDay || _resolvedDuration > Duration.zero);

  /// The start instant implied by the currently picked date and time.
  DateTime get _startInstant {
    final date = _selectedDate!;
    return TimeZones.fromZone(
      year: date.year,
      month: date.month,
      day: date.day,
      hour: _selectedTime?.hour ?? 0,
      minute: _selectedTime?.minute ?? 0,
      zoneName: _timeZone,
    );
  }

  /// The end instant implied by the multi-day fields, or null if unset.
  DateTime? get _endInstant {
    final endDate = _endDate;
    if (endDate == null) return null;
    return TimeZones.fromZone(
      year: endDate.year,
      month: endDate.month,
      day: endDate.day,
      hour: _endTime?.hour ?? 0,
      minute: _endTime?.minute ?? 0,
      zoneName: _timeZone,
    );
  }

  /// The duration to store.
  ///
  /// For a multi-day event this is the gap between the two picked *instants*,
  /// not a count of days times 24h. That is what keeps a span crossing a
  /// daylight-saving boundary ending at the wall-clock time the user chose:
  /// the transition is already baked into the instants.
  Duration get _resolvedDuration {
    if (!_isMultiDay) return _selectedDuration;
    final end = _endInstant;
    if (end == null) return _selectedDuration;
    return end.difference(_startInstant);
  }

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
    // The picked wall-clock values are read as a time *in the event's zone*,
    // then converted to the instant to store. Building a bare local DateTime
    // here would silently reinterpret the reading in the device's zone.
    final dateTime = _startInstant;

    DateTime? endDate;
    if (_selectedRecurrence != EventRecurrence.none) {
      endDate = _repeatIndefinitely
          ? DateConstants.indefiniteRecurrenceDate
          : _recurrenceEndDate;
    }

    return EventFormValues(
      name: _eventNameController.text.trim(),
      time: dateTime,
      duration: normalizeEventDuration(_resolvedDuration),
      timeZone: _timeZone,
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

  Future<void> _pickEndDate() async {
    final start = _selectedDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? start.add(const Duration(days: 1)),
      // An end before the start is not a shorter event, it is nonsense, so the
      // picker refuses it rather than validating after the fact.
      firstDate: start,
      lastDate: start.add(
        const Duration(days: DurationConstants.maxSpanDays),
      ),
    );
    if (picked != null) {
      setState(() {
        _endDate = normalizeDate(picked);
        _endDateController.text = DateFormat.yMMMd().format(_endDate!);
      });
      _notifyValidity();
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _endTime = picked;
        _endTimeController.text = picked.format(context);
      });
      _notifyValidity();
    }
  }

  /// Turns multi-day mode on or off.
  ///
  /// Switching on seeds an end one day out so the event is immediately valid;
  /// switching off restores the previous timed duration rather than leaving a
  /// multi-day length behind on a single-day event.
  void _setMultiDay(bool value) {
    setState(() {
      _isMultiDay = value;
      if (!value) {
        _endDate = null;
        _endTime = null;
        _endDateController.text = '';
        _endTimeController.text = '';
        _selectedDuration = normalizeEventDuration(
          _selectedDuration,
          max: DurationConstants.maxTimedDuration,
        );
        return;
      }
      final start = _selectedDate ?? normalizeDate(DateTime.now());
      _endDate ??= start.add(const Duration(days: 1));
      _endTime ??= _selectedTime;
      _endDateController.text = DateFormat.yMMMd().format(_endDate!);
      final endTime = _endTime;
      if (endTime != null) _endTimeController.text = endTime.format(context);
    });
    _notifyValidity();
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

  /// "4 days · 3d 8h" — the day count the calendar will paint alongside the
  /// exact length, so a mis-picked end time is obvious before saving.
  ///
  /// Runs the candidate through a throwaway [Event] so the count comes from the
  /// same tested `spannedDays` the calendar uses, rather than a second
  /// implementation here that could disagree with it.
  String _spanSummary() {
    final duration = _resolvedDuration;
    if (duration <= Duration.zero) return 'End must be after the start';

    final probe = Event(
      id: '',
      name: '',
      time: _startInstant,
      duration: duration,
      timeZone: _timeZone,
    );
    final days = probe.spanDayCount(_timeZone);
    return '$days ${days == 1 ? 'day' : 'days'} · ${formatDuration(duration)}';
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
        const SizedBox(height: 8),

        // The zone the date and time above are read in. Shown rather than
        // editable: the zone comes from the profile default, so there is one
        // place to change it instead of two that can disagree.
        Row(
          children: [
            Icon(
              Icons.public,
              size: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Times in ${TimeZones.displayName(_timeZone)} '
                '(${TimeZones.offsetLabel(_timeZone)})',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Multi-day toggle. Past a day users think in end dates ("through
        // Friday") rather than in hours, so the duration dropdown gives way to
        // an explicit end.
        CheckboxListTile(
          title: const Text('Multi-day event'),
          subtitle: _isMultiDay
              ? Text(_spanSummary())
              : const Text('Spans more than one day'),
          value: _isMultiDay,
          onChanged: (value) => _setMultiDay(value ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
        ),
        const SizedBox(height: 8),

        if (!_isMultiDay)
          EventDurationSelector(
            selectedDuration: _selectedDuration,
            onDurationSelected: (duration) =>
                setState(() => _selectedDuration = duration),
          )
        else
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _endDateController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'End Date',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.event_available),
                  ),
                  onTap: _pickEndDate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _endTimeController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'End Time',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.access_time),
                  ),
                  onTap: _pickEndTime,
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
