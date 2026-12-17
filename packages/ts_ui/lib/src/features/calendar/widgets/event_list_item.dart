// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import '../../../core/widgets/event_marker.dart';

import 'package:intl/intl.dart';
import 'package:ts_state/ts_state.dart';
import '../dialogs/edit_event_dialog.dart';

class EventListItem extends ConsumerStatefulWidget {
  final Event event;
  final bool showDate;
  final String? calendarName;

  const EventListItem({
    super.key,
    required this.event,
    this.showDate = true,
    this.calendarName,
  });

  @override
  ConsumerState<EventListItem> createState() => _EventListItemState();
}

class _EventListItemState extends ConsumerState<EventListItem> {
  bool _isHovered = false;

  Event get event => widget.event;

  void _onTap(BuildContext context) {
    // Repeating events open editor instead of copy mode
    if (event.recurrence != EventRecurrence.none) {
      _openEditDialog(context);
      return;
    }

    ref.read(interactionModeStateProvider.notifier).setCopy();
    ref.read(copyEventStateProvider.notifier).set(event);
  }

  void _openEditDialog(BuildContext context) {
    // Fetch source event (with original start time) rather than expanded occurrence
    final sourceEvent = ref.read(sourceEventProvider(event.id));
    if (sourceEvent == null) return;

    showDialog(
      context: context,
      builder: (context) => EditEventDialog(event: sourceEvent),
    );
  }

  Future<void> _onDelete(BuildContext context) async {
    if (event.calendarId == null) return;

    try {
      await ref.read(calendarMutationsProvider.notifier).deleteEventOptimistic(
            calendarId: event.calendarId!,
            eventId: event.id,
          );
    } catch (e) {
      if (context.mounted) {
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

  String _recurrenceToShortLabel(EventRecurrence recurrence) {
    switch (recurrence) {
      case EventRecurrence.none:
        return '';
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
    final copyMode = ref.watch(interactionModeStateProvider);
    final copiedEvent = ref.watch(copyEventStateProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Check if this event is the one being copied (Freezed provides value equality)
    final isCopied =
        copyMode == InteractionMode.copy &&
        copiedEvent != null &&
        copiedEvent == event;

    // Use passed name or look up via scoped provider (avoids watching all calendars)
    final String displayCalendarName =
        widget.calendarName ?? ref.watch(calendarNameProvider(event.calendarId ?? ''));

    // Render the instant as wall-clock time in the event's own zone, not the
    // device's, so an event reads at the time it was entered.
    final zone = event.resolvedTimeZone(ref.watch(defaultTimeZoneProvider));
    final isMultiDay = event.isMultiDay(zone);
    final (:dateStr, :timeStr, :durationStr) = _whenLabels(event, zone, isMultiDay);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: event.color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: EventMarker(
            shape: event.shape,
            color: event.color,
            size: 16,
          ),
        ),
      ),
      title: Text(
        event.name,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Row(
        children: [
          Icon(
            Icons.calendar_today,
            size: 12,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              displayCalendarName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Multi-day indicator
          if (isMultiDay) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.date_range,
              size: 12,
              color: colorScheme.secondary,
            ),
            const SizedBox(width: 2),
            Text(
              '${event.spanDayCount(zone)} days',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.secondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          // Recurrence indicator
          if (event.recurrence != EventRecurrence.none) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.repeat,
              size: 12,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 2),
            Text(
              _recurrenceToShortLabel(event.recurrence),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (widget.showDate)
                Text(
                  dateStr,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              Text(
                timeStr,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (durationStr != null)
                Text(
                  durationStr,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
            ],
          ),
          // Delete button - visible on hover for desktop users
          AnimatedOpacity(
            opacity: _isHovered ? 1.0 : 0.0,
            duration: AppDurations.animationFast,
            child: SizedBox(
              width: _isHovered ? 40 : 0,
              child: _isHovered
                  ? IconButton(
                      icon: Icon(
                        Icons.close,
                        size: 18,
                        color: colorScheme.error,
                      ),
                      onPressed: () => _onDelete(context),
                      tooltip: 'Delete event',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    )
                  : null,
            ),
          ),
        ],
      ),
      // Highlight when copied with theme-aware colors
      tileColor: isCopied ? colorScheme.primaryContainer : null,
      shape: isCopied
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colorScheme.primary, width: 2),
            )
          : null,
      onTap: () => _onTap(context),
    ),
    );
  }
}

/// Date, time and length labels for an event row.
///
/// A multi-day event shows its range rather than a single date, so a row pulled
/// from the middle of a trip still says what it belongs to.
///
/// A timed event is rendered as wall-clock time in its own zone, not the
/// device's, so it reads at the time it was entered. An all-day event is a
/// floating date with no time or zone: it reads "All day", its range ends on
/// its last date (not the exclusive midnight after it), and the day-count badge
/// already says how long it is.
({String dateStr, String timeStr, String? durationStr}) _whenLabels(
  Event event,
  String zone,
  bool isMultiDay,
) {
  final format = DateFormat.MMMd();
  String range(DateTime first, DateTime last) => isMultiDay
      ? '${format.format(first)} – ${format.format(last)}'
      : format.format(first);

  if (event.allDay) {
    return (
      dateStr: range(event.firstDay, event.lastDay),
      timeStr: 'All day',
      durationStr: null,
    );
  }

  final localStart = TimeZones.toZone(event.time, zone);
  return (
    dateStr: range(localStart, TimeZones.toZone(event.endTime, zone)),
    timeStr: DateFormat.jm().format(localStart),
    durationStr: formatDuration(event.duration),
  );
}
