# Event Time Model — Duration & Time Zone

Status: **Flutter side complete. The backend does not persist either field yet
— see [Backend work](#backend-work-required).**

## What changed

`Event` gained two fields:

| Field | Type | Wire key | Default |
|---|---|---|---|
| `duration` | `Duration` | `durationMinutes` (int) | 1 hour |
| `timeZone` | `String?` | `timeZone` (IANA name) | null → user's default |

Plus a device-local user preference for the default zone, defaulting to
`America/New_York`.

## The model

**`Event.time` is an absolute instant; `Event.timeZone` says how to read it.**

This is the same split Google Calendar uses (`start.dateTime` +
`start.timeZone`), and it is the only shape that survives daylight saving. A
fixed UTC offset cannot: `America/New_York` is −05:00 in January and −04:00 in
July, so an event stored as "9am at −05:00" drifts to 10am after the spring
transition. Storing the IANA zone name lets the tz database resolve the right
offset for each occurrence's own date — which matters most for recurring events,
where later occurrences fall on the other side of a transition.

Conversion lives in `TimeZones` (`ts_core`), backed by `package:timezone`:

- `TimeZones.fromZone(...)` — wall-clock reading in a zone → UTC instant. Used
  when **saving**: the user picks "9:00" meaning 9am *in their zone*.
- `TimeZones.toZone(instant, zone)` — instant → wall-clock reading. Used when
  **displaying**.

Both fall back to UTC rather than throwing if a zone name no longer resolves, so
a zone dropped between tzdata releases degrades instead of breaking the calendar.

`TimeZones.initialize()` loads the database and is called from `main.dart` and
`main_mock.dart` before `runApp`.

## Why `timeZone` is nullable

Null means "inherit the user's default" — the state of every event created
before the field existed, and of every event the current backend returns.
`EventX.resolvedTimeZone(fallback)` is the accessor; reading `timeZone`
directly is a bug waiting to happen.

Making it non-null with a default would have baked `America/New_York` into every
legacy event regardless of where its author actually was, which is a wrong
answer rather than an unknown one.

## Why the default zone is device-local

`AppUser` has no zone field and the API has no endpoint for one, so the
preference is stored via `UserPreferences` (secure storage, the only key-value
store the app already depends on).

Consequence: **the preference does not follow the user between devices.**
`UserPreferences` is an interface precisely so a server-backed implementation can
replace it without touching the providers or UI. Adding `defaultTimeZone` to the
user profile endpoint is the natural fix.

## UI

- **Profile → Default Time Zone** opens a searchable picker over ~50 curated
  zones (`TimeZoneConstants.commonZones`), matching on IANA name, friendly name
  and current UTC offset, so "york", "america/new" and "-05:00" all find US
  Eastern. Any zone already chosen is folded into the list so a value set
  elsewhere is never dropped.
- **New/Edit event → Duration** is a dropdown of presets (15m → 24h) plus a
  "Custom…" entry opening an hours/minutes dialog. A duration that is not a
  preset is folded into the list rather than snapping to the nearest one.
- The event form shows which zone its date and time are read in. It is a label,
  not a field: the zone comes from the profile, so there is one place to change
  it instead of two that can disagree. **Editing an event keeps the zone it was
  authored in** rather than silently re-zoning it to the current default.
- The event list renders each event in its own zone and shows its duration.

## Backend work required

The client sends `durationMinutes` and `timeZone`; Django currently ignores both
and returns them absent, so **neither value survives a round-trip**. Within a
session the local optimistic copy carries them, which is why the UI looks
correct until a poll replaces it.

To finish:

1. Add `duration_minutes` (int, default 60) and `time_zone` (char, nullable) to
   the `Event` model, with a migration.
2. Add both to the serializer, validating `time_zone` against the IANA database
   and `duration_minutes` against the 5-minute/24-hour bounds the client
   enforces (`DurationConstants`).
3. Bump the API version and update
   [TIMESHARE_API_REFERENCE.md](../TIMESHARE_API_REFERENCE.md).
4. Backfill: leave `time_zone` null on existing rows — null correctly means
   "unknown, inherit the user's default", and guessing would be worse.

Estimated 2–3 days, backend only.

## Known limitations

- **Duration is capped at 24h**, so multi-day events cannot be expressed. That
  needs an explicit end date, not a longer duration.
- **Recurring events** store one zone for the series. This is correct for the
  usual case (a weekly meeting at 9am local stays 9am local across a DST
  transition) but cannot express a series pinned to a fixed UTC instant.
- **All-day events** are not modelled; every event is timed.
- `EventRecurrence` still lacks the `biweekly` value the API reference
  documents — unrelated to this change, but in the same area.

## Tests

```bash
cd packages/ts_core   && flutter test   # TimeZones conversion + DST, duration formatting
cd packages/ts_domain && flutter test   # Event duration/timeZone serialisation
cd packages/ts_state  && flutter test   # default-zone preference
```
