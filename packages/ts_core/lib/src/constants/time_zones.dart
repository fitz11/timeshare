// SPDX-License-Identifier: AGPL-3.0-or-later

/// Time-zone and event-duration constants.
abstract class TimeZoneConstants {
  /// Default IANA zone for a user who has not chosen one.
  ///
  /// US Eastern — "EST New York" — which observes DST, so the actual offset is
  /// −05:00 or −04:00 depending on the date. Storing the IANA name rather than
  /// a fixed offset is what makes that work.
  static const String defaultZone = 'America/New_York';

  /// UTC, used as the fallback when a stored zone name is not in the database
  /// (a zone renamed or removed between tzdata releases, say).
  static const String utcZone = 'UTC';

  /// Zones offered in the profile picker.
  ///
  /// A curated list rather than the full ~600-entry IANA database: a scrolling
  /// list of every zone is unusable, and these cover the overwhelming majority
  /// of users. The picker also keeps any zone already stored on the profile, so
  /// a value set elsewhere is never silently dropped.
  static const List<String> commonZones = [
    'America/New_York',
    'America/Chicago',
    'America/Denver',
    'America/Phoenix',
    'America/Los_Angeles',
    'America/Anchorage',
    'Pacific/Honolulu',
    'America/Toronto',
    'America/Vancouver',
    'America/Mexico_City',
    'America/Bogota',
    'America/Sao_Paulo',
    'America/Argentina/Buenos_Aires',
    'UTC',
    'Europe/London',
    'Europe/Dublin',
    'Europe/Lisbon',
    'Europe/Madrid',
    'Europe/Paris',
    'Europe/Berlin',
    'Europe/Amsterdam',
    'Europe/Zurich',
    'Europe/Rome',
    'Europe/Stockholm',
    'Europe/Warsaw',
    'Europe/Athens',
    'Europe/Kyiv',
    'Europe/Istanbul',
    'Europe/Moscow',
    'Africa/Lagos',
    'Africa/Cairo',
    'Africa/Johannesburg',
    'Africa/Nairobi',
    'Asia/Jerusalem',
    'Asia/Dubai',
    'Asia/Karachi',
    'Asia/Kolkata',
    'Asia/Dhaka',
    'Asia/Bangkok',
    'Asia/Jakarta',
    'Asia/Shanghai',
    'Asia/Hong_Kong',
    'Asia/Singapore',
    'Asia/Manila',
    'Asia/Seoul',
    'Asia/Tokyo',
    'Australia/Perth',
    'Australia/Adelaide',
    'Australia/Brisbane',
    'Australia/Sydney',
    'Pacific/Auckland',
  ];

  /// Storage key for the user's chosen default zone.
  static const String defaultZoneStorageKey = 'timeshare_default_time_zone';
}
