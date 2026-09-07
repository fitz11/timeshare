// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../constants/time_zones.dart';

/// IANA time-zone helpers backed by `package:timezone`.
///
/// The app stores an *instant* (`Event.time`, always UTC on the wire) plus the
/// IANA zone the event was authored in. Keeping the zone name rather than a
/// fixed UTC offset is what makes daylight-saving work: `America/New_York` is
/// −05:00 in January and −04:00 in July, and only the tz database knows which
/// applies to a given date.
abstract final class TimeZones {
  static bool _initialised = false;

  /// Loads the tz database. Safe to call more than once.
  ///
  /// Must run before any other method here, so entry points call it during
  /// startup. Everything below degrades to UTC rather than throwing if it
  /// somehow has not.
  static void initialize() {
    if (_initialised) return;
    tz_data.initializeTimeZones();
    _initialised = true;
  }

  /// Whether [name] resolves to a zone in the database.
  static bool isValid(String name) {
    if (!_initialised) return false;
    try {
      tz.getLocation(name);
      return true;
    } on tz.LocationNotFoundException {
      return false;
    }
  }

  /// Resolves [name] to a location, falling back to UTC.
  ///
  /// A stored name can stop resolving when tzdata drops or renames a zone, and
  /// an unusable preference should not take the calendar down with it.
  static tz.Location _location(String name) {
    if (!_initialised) initialize();
    try {
      return tz.getLocation(name);
    } on tz.LocationNotFoundException {
      return tz.getLocation(TimeZoneConstants.utcZone);
    }
  }

  /// Reads [instant] as wall-clock time in [zoneName].
  ///
  /// Use for display: the same instant is 09:00 in New York and 14:00 in
  /// London, and this returns the local reading for the requested zone.
  static DateTime toZone(DateTime instant, String zoneName) =>
      tz.TZDateTime.from(instant.toUtc(), _location(zoneName));

  /// Builds the instant at which the given wall-clock time occurs in
  /// [zoneName].
  ///
  /// Use when saving: the user picks "9:00 on 4 March" meaning 9am *in their
  /// zone*, and this converts that reading into the UTC instant to store.
  static DateTime fromZone({
    required int year,
    required int month,
    required int day,
    int hour = 0,
    int minute = 0,
    required String zoneName,
  }) {
    final location = _location(zoneName);
    return tz.TZDateTime(location, year, month, day, hour, minute).toUtc();
  }

  /// UTC offset of [zoneName] at [instant] (defaults to now), e.g. `-04:00`.
  ///
  /// Computed at an instant rather than statically because the offset changes
  /// across a DST boundary.
  static String offsetLabel(String zoneName, {DateTime? instant}) {
    final moment = tz.TZDateTime.from(
      (instant ?? DateTime.now()).toUtc(),
      _location(zoneName),
    );
    final offset = moment.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final absolute = offset.abs();
    final hours = absolute.inHours.toString().padLeft(2, '0');
    final minutes = (absolute.inMinutes % 60).toString().padLeft(2, '0');
    return 'UTC$sign$hours:$minutes';
  }

  /// Human-readable zone name: `America/New_York` → `New York (America)`.
  static String displayName(String zoneName) {
    final parts = zoneName.split('/');
    if (parts.length < 2) return zoneName;
    final city = parts.last.replaceAll('_', ' ');
    final region = parts.first.replaceAll('_', ' ');
    return '$city ($region)';
  }

  /// Zone name with its current offset, for pickers and summaries.
  static String labelWithOffset(String zoneName, {DateTime? instant}) =>
      '${displayName(zoneName)} · ${offsetLabel(zoneName, instant: instant)}';
}
