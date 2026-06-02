// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/data/models/event/event.dart';
import 'package:timeshare/providers/cal/cal_providers.dart';
import 'package:timeshare/services/logging/app_logger.dart';
import 'package:timeshare/ui/features/calendar/widgets/event_form.dart';

final _logger = AppLogger();
const _tag = 'CreateEventDialog';

/// Dialog for creating a new event.
class CreateEventDialog extends ConsumerStatefulWidget {
  final String calendarId;
  final String calendarName;

  const CreateEventDialog({
    super.key,
    required this.calendarId,
    required this.calendarName,
  });

  @override
  ConsumerState<CreateEventDialog> createState() => _CreateEventDialogState();
}

class _CreateEventDialogState extends ConsumerState<CreateEventDialog> {
  final _formKey = GlobalKey<EventFormState>();
  bool _canSubmit = false;

  void _onSubmitted() {
    final values = _formKey.currentState?.currentValues();
    if (values == null || values.name.isEmpty) return;

    final newEvent = Event(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: values.name,
      time: values.time,
      color: values.color,
      shape: values.shape,
      recurrence: values.recurrence,
      recurrenceEndDate: values.recurrenceEndDate,
    );

    _logger.info('Creating event: ${newEvent.name}', tag: _tag);

    // Close dialog immediately (optimistic), then run the mutation.
    Navigator.pop(context);
    _addEventAsync(newEvent);
  }

  Future<void> _addEventAsync(Event newEvent) async {
    try {
      await ref
          .read(calendarMutationsProvider.notifier)
          .addEventOptimistic(calendarId: widget.calendarId, event: newEvent);
    } catch (e) {
      if (mounted) {
        _logger.error('Failed to create event', error: e, tag: _tag);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create event: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: AppDurations.snackbar,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: LayoutConstants.dialogMaxWidth,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Add Event to ${widget.calendarName}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Form
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: EventForm(
                  key: _formKey,
                  onValidityChanged: (valid) =>
                      setState(() => _canSubmit = valid),
                ),
              ),
            ),

            // Actions
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _canSubmit ? _onSubmitted : null,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, size: 20),
                        SizedBox(width: 4),
                        Text('Add Event'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
