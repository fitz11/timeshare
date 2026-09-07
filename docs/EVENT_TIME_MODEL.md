# Event Time Model — Duration, Time Zone & Multi-Day Events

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

## Multi-day events

An event spans multiple days simply by having a duration longer than the
remainder of its first day. No extra field: the span is `time` →
`time + duration`, and `EventX.spannedDays(zone)` derives the calendar days it
covers.

Three things make this work:

**Days come from the event's own zone.** `spannedDays` converts to the event's
zone before taking the date. Filing by the raw UTC instant would put a 22:00
New York event on the following day for anyone whose offset had already rolled
over.

**The end is exclusive.** An event ending at exactly midnight belongs to the day
before — a 22:00–00:00 slot is one evening, not two days. Without this every
event ending at midnight would paint a spurious marker on the next day.

**The duration is the gap between the two picked instants**, not a day count
times 24h. That is what makes a span crossing a daylight-saving boundary end at
the wall-clock time the user chose: the transition is already baked into the
instants, so a "9am Saturday to 5pm Tuesday" trip across the spring transition
stores 71 hours, not 72, and renders back as 5pm.

`expandedEventsMapProvider` files each occurrence under *every* day it covers,
so multi-day events show a marker on each date. `visibleEventsProvider` then
de-duplicates the flat list by `(id, start)` — by id alone would collapse a
recurring event's occurrences, which legitimately share an id.

### Expansion guards

Two caps, both safety valves rather than product rules:

- `DurationConstants.maxSpanDays` (366) bounds one occurrence, so a mistyped end
  date cannot ask the calendar to paint tens of thousands of cells.
- `DurationConstants.maxExpandedDayEntries` (2000) bounds one event across *all*
  its occurrences. A daily-recurring event that also spans a month would
  otherwise generate ~11,000 entries.

## UI

- **Profile → Default Time Zone** opens a searchable picker over ~50 curated
  zones (`TimeZoneConstants.commonZones`), matching on IANA name, friendly name
  and current UTC offset, so "york", "america/new" and "-05:00" all find US
  Eastern. Any zone already chosen is folded into the list so a value set
  elsewhere is never dropped.
- **New/Edit event → Duration** is a dropdown of presets (15m → 24h) plus a
  "Custom…" entry opening an hours/minutes dialog. A duration that is not a
  preset is folded into the list rather than snapping to the nearest one.
- **New/Edit event → Multi-day event** swaps that dropdown for an end date and
  end time, because past a day users think in end dates ("through Friday")
  rather than in hours. The toggle seeds an end one day out so the event is
  valid immediately, shows a running "4 days · 3d 8h" summary, and the end-date
  picker will not select a date before the start. Editing a multi-day event
  reopens in multi-day mode rather than collapsing to its first day.
- The event form shows which zone its date and time are read in. It is a label,
  not a field: the zone comes from the profile, so there is one place to change
  it instead of two that can disagree. **Editing an event keeps the zone it was
  authored in** rather than silently re-zoning it to the current default.
- The event list renders each event in its own zone and shows its duration.
  A multi-day event shows a date range and a day-count badge, so a row pulled
  from the middle of a trip still says what it belongs to.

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

- **All-day events are not modelled**; every event is timed. Multi-day events
  therefore carry a start and end time even when the user only cares about
  dates, and a vacation is entered as e.g. 00:00 Monday → 23:59 Friday rather
  than "Mon–Fri". This is the most natural follow-up: it needs an `allDay` flag,
  date-only rendering, and Google's `start.date` rather than `start.dateTime`.
- **Recurring events** store one zone for the series. This is correct for the
  usual case (a weekly meeting at 9am local stays 9am local across a DST
  transition) but cannot express a series pinned to a fixed UTC instant. Note a
  recurring *multi-day* event stores one duration for every occurrence, so an
  occurrence crossing a DST boundary ends an hour off from the others.
- **The calendar draws a marker per day, not a continuous bar.** A multi-day
  event reads as a dot on each of its days rather than a bar spanning them,
  which is a `table_calendar` rendering change, not a model one.
- **Duration is capped at 365 days.**
- `EventRecurrence` still lacks the `biweekly` value the API reference
  documents — unrelated to this change, but in the same area.

## Tests

```bash
cd packages/ts_core   && flutter test   # TimeZones conversion + DST, duration formatting
cd packages/ts_domain && flutter test   # duration/timeZone serialisation, day spans
cd packages/ts_state  && flutter test   # default-zone preference, multi-day expansion
cd packages/ts_ui     && flutter test   # duration and multi-day form controls
```
