// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_state/ts_state.dart';
import '../../../core/widgets/event_marker.dart';
import '../../../core/widgets/legacy_material_scope.dart';

DateTime today = normalizeDate(DateTime.now());
DateTime start = today.subtract(AppDurations.eventHorizon);
DateTime end = today.add(AppDurations.eventHorizon);

class CalendarWidget extends ConsumerWidget {
  final Map<DateTime, List<Event>> eventsMap;
  const CalendarWidget({super.key, required this.eventsMap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDay = ref.watch(selectedDayProvider);
    final focusedDay = ref.watch(focusedDayProvider);
    final calendarFormat = ref.watch(calendarFormatStateProvider);
    final copyMode = ref.watch(interactionModeStateProvider);
    final copiedEvent = ref.watch(copyEventStateProvider);

    // Use theme colors instead of hardcoded Colors.blue
    final copyModeColor = Theme.of(context).colorScheme.primary;

    final headerStyle = copyMode == InteractionMode.copy
        ? HeaderStyle(
            titleCentered: true,
            formatButtonVisible: false,
            titleTextStyle: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: copyModeColor,
            ),
            leftChevronIcon: Icon(Icons.chevron_left, color: copyModeColor),
            rightChevronIcon: Icon(Icons.chevron_right, color: copyModeColor),
          )
        : const HeaderStyle(titleCentered: true, formatButtonVisible: false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Cancel chip when in copy mode
        if (copyMode == InteractionMode.copy && copiedEvent != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ActionChip(
              avatar: const Icon(Icons.copy, size: 18),
              label: Text(
                'Copying "${copiedEvent.name}" - Tap to cancel',
                overflow: TextOverflow.ellipsis,
              ),
              onPressed: () {
                ref.read(copyEventStateProvider.notifier).clear();
                ref.read(interactionModeStateProvider.notifier).setNormal();
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        // table_calendar still builds on the legacy Material library.
        LegacyMaterialScope(
          child: TableCalendar(
      focusedDay: focusedDay,
      firstDay: start,
      lastDay: end,
      selectedDayPredicate: (day) => isSameDay(selectedDay, day),
      calendarFormat: calendarFormat,
      headerStyle: headerStyle,
      sixWeekMonthsEnforced: true,
      startingDayOfWeek: StartingDayOfWeek.sunday,
      calendarStyle: const CalendarStyle(outsideDaysVisible: true),
      onDaySelected: (selectedDay, newFocusedDay) =>
          _onDaySelected(context, ref, selectedDay, newFocusedDay),
      eventLoader: (day) => eventsMap[normalizeDate(day)] ?? [],
      onHeaderTapped: (day) {
        final wasInCopyMode = ref.read(interactionModeStateProvider) == InteractionMode.copy;
        ref.read(copyEventStateProvider.notifier).clear();
        if (ref.read(interactionModeStateProvider) == InteractionMode.normal) {
          ref.read(selectedDayProvider.notifier).clear();
        }
        ref.read(interactionModeStateProvider.notifier).setNormal();
        if (wasInCopyMode) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
        }
      },
      onFormatChanged: (format) {
        ref.read(calendarFormatStateProvider.notifier).set(format);
      },
      onPageChanged: (newFocusedDay) {
        ref.read(focusedDayProvider.notifier).set(newFocusedDay);
      },
      calendarBuilders: CalendarBuilders(
        markerBuilder: (context, date, events) {
          if (events.isEmpty) return const SizedBox();
          final typedEvents = events.cast<Event>();

          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: typedEvents.take(4).map((event) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 0.5),
                child: EventMarker(
                  shape: event.shape,
                  color: event.color,
                ),
              );
            }).toList(),
          );
        },
      ),
    ),
        ),
      ],
    );
  }

  void _onDaySelected(BuildContext context, WidgetRef ref, DateTime selectedDay, DateTime focusedDay) {
    ref.read(focusedDayProvider.notifier).set(focusedDay);
    ref.read(selectedDayProvider.notifier).select(selectedDay);

    // Handle copy mode
    final mode = ref.read(interactionModeStateProvider);
    final copiedEvent = ref.read(copyEventStateProvider);
    if (mode == InteractionMode.copy && copiedEvent != null) {
      _copyEvent(context, ref, selectedDay, copiedEvent);
    }
  }

  Future<void> _copyEvent(BuildContext context, WidgetRef ref, DateTime targetDate, Event sourceEvent) async {
    // Preserve the source event's wall-clock time *in its own zone* when
    // copying to a new date. Reading `time.hour` off the stored instant would
    // use the device's zone instead, shifting a copied event by the offset
    // between them. Duration carries over untouched, so copying a multi-day
    // event produces a span of the same length starting on the target date.
    // An all-day event has no time of day to preserve: it simply moves to the
    // target date, staying a floating midnight-UTC date.
    final DateTime targetDateTime;
    if (sourceEvent.allDay) {
      targetDateTime = AllDayDates.start(targetDate);
    } else {
      final zone = sourceEvent.resolvedTimeZone(
        ref.read(defaultTimeZoneProvider),
      );
      final sourceLocal = TimeZones.toZone(sourceEvent.time, zone);
      targetDateTime = TimeZones.fromZone(
        year: targetDate.year,
        month: targetDate.month,
        day: targetDate.day,
        hour: sourceLocal.hour,
        minute: sourceLocal.minute,
        zoneName: zone,
      );
    }
    final copied = sourceEvent.copyWith(
      id: '', // New ID will be generated
      time: targetDateTime,
    );
    // Keep the source event selected for additional copies
    ref.read(copyEventStateProvider.notifier).set(sourceEvent);

    if (copied.calendarId == null) return;

    // Use optimistic mutation for instant feedback
    try {
      await ref
          .read(calendarMutationsProvider.notifier)
          .addEventOptimistic(calendarId: copied.calendarId!, event: copied);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to copy event: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: AppDurations.snackbar,
          ),
        );
      }
    }
  }
}
