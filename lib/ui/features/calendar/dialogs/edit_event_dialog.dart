// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/data/models/event/event.dart';
import 'package:timeshare/providers/cal/cal_providers.dart';
import 'package:timeshare/services/logging/app_logger.dart';
import 'package:timeshare/ui/features/calendar/widgets/event_form.dart';

final _logger = AppLogger();
const _tag = 'EditEventDialog';

/// Dialog for editing an existing event.
class EditEventDialog extends ConsumerStatefulWidget {
  final Event event;

  const EditEventDialog({
    super.key,
    required this.event,
  });

  @override
  ConsumerState<EditEventDialog> createState() => _EditEventDialogState();
}

class _EditEventDialogState extends ConsumerState<EditEventDialog> {
  final _formKey = GlobalKey<EventFormState>();
  bool _canSubmit = false;

  void _onSubmitted() {
    final values = _formKey.currentState?.currentValues();
    if (values == null || values.name.isEmpty) return;

    final updatedEvent = widget.event.copyWith(
      name: values.name,
      time: values.time,
      color: values.color,
      shape: values.shape,
      recurrence: values.recurrence,
      recurrenceEndDate: values.recurrenceEndDate,
    );

    _logger.info('Updating event: ${updatedEvent.name}', tag: _tag);

    // Close dialog immediately (optimistic), then run the mutation.
    Navigator.pop(context);
    if (widget.event.calendarId != null) {
      _updateEventAsync(updatedEvent);
    }
  }

  Future<void> _updateEventAsync(Event updatedEvent) async {
    try {
      await ref.read(calendarMutationsProvider.notifier).updateEventOptimistic(
            calendarId: widget.event.calendarId!,
            event: updatedEvent,
          );
    } catch (error) {
      if (mounted) {
        _logger.error('Failed to update event', error: error, tag: _tag);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update event: $error'),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: AppDurations.snackbar,
          ),
        );
      }
    }
  }

  void _onDelete() {
    if (widget.event.calendarId == null) return;

    _logger.info('Deleting event: ${widget.event.name}', tag: _tag);

    // Close dialog immediately (optimistic), then run the delete.
    Navigator.pop(context);
    _deleteEventAsync();
  }

  Future<void> _deleteEventAsync() async {
    try {
      await ref.read(calendarMutationsProvider.notifier).deleteEventOptimistic(
            calendarId: widget.event.calendarId!,
            eventId: widget.event.id,
          );
    } catch (e) {
      if (mounted) {
        _logger.error('Failed to delete event', error: e, tag: _tag);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete event: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: AppDurations.snackbar,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final calendarName = ref.watch(
      calendarNameProvider(widget.event.calendarId ?? ''),
    );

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
                      'Edit Event',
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Calendar name (read-only info)
                    Text(
                      'Calendar: $calendarName',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 16),
                    EventForm(
                      key: _formKey,
                      initialEvent: widget.event,
                      allowPastDates: true,
                      onValidityChanged: (valid) =>
                          setState(() => _canSubmit = valid),
                    ),
                  ],
                ),
              ),
            ),

            // Actions
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  // Delete button on the left
                  TextButton.icon(
                    onPressed: _onDelete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const Spacer(),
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
                        Icon(Icons.save, size: 20),
                        SizedBox(width: 4),
                        Text('Save'),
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
