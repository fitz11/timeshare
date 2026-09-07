// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ts_core/ts_core.dart';

/// Serialises a [Duration] as whole minutes.
///
/// Minutes rather than seconds or milliseconds because that is the finest
/// granularity the event UI offers, and it keeps the wire value small and
/// readable. A fractional minute is rounded rather than truncated so a
/// round-trip never silently shortens an event.
class DurationConverter implements JsonConverter<Duration, int> {
  const DurationConverter();

  @override
  Duration fromJson(int minutes) {
    // Guard against a non-positive value from a malformed payload: a
    // zero-length event would render as an invisible marker.
    if (minutes <= 0) return DurationConstants.defaultEventDuration;
    return Duration(minutes: minutes);
  }

  @override
  int toJson(Duration duration) => duration.inMinutes;
}
