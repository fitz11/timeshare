// SPDX-License-Identifier: AGPL-3.0-or-later

import '../constants/durations.dart';

/// Formats [duration] compactly for labels and pickers: `45m`, `1h`, `1h 30m`.
///
/// Whole hours drop the minute part so the common cases read as `1h` rather
/// than `1h 0m`.
String formatDuration(Duration duration) {
  final totalMinutes = duration.inMinutes;
  if (totalMinutes <= 0) return '0m';

  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;

  if (hours == 0) return '${minutes}m';
  if (minutes == 0) return '${hours}h';
  return '${hours}h ${minutes}m';
}

/// Long form for summaries: `1 hour 30 minutes`, `45 minutes`.
String formatDurationLong(Duration duration) {
  final totalMinutes = duration.inMinutes;
  if (totalMinutes <= 0) return '0 minutes';

  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  final parts = <String>[
    if (hours > 0) '$hours ${hours == 1 ? 'hour' : 'hours'}',
    if (minutes > 0) '$minutes ${minutes == 1 ? 'minute' : 'minutes'}',
  ];
  return parts.join(' ');
}

/// Clamps [duration] into an acceptable range and snaps it to a whole number of
/// minutes, so a value from any source is one the UI can represent.
///
/// [max] defaults to the model's ceiling. The timed-duration picker passes
/// [DurationConstants.maxTimedDuration] instead, since anything longer is
/// entered as a multi-day event with an explicit end date.
Duration normalizeEventDuration(
  Duration duration, {
  Duration max = DurationConstants.maxEventDuration,
}) {
  if (duration < DurationConstants.minEventDuration) {
    return DurationConstants.minEventDuration;
  }
  if (duration > max) return max;
  return Duration(minutes: duration.inMinutes);
}
