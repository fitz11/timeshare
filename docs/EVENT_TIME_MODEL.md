# Event Time Model — Duration, Time Zone, Multi-Day & All-Day Events

Status: **Flutter side complete. Backend support for all three fields is written
on the squishygoose `feat/event-time-fields` branch but not yet deployed — see
[Backend](#backend).**

## What changed

`Event` gained three fields:

| Field | Type | Wire key | Default |
|---|---|---|---|
| `duration` | `Duration` | `durationMinutes` (int) | 1 hour |
| `timeZone` | `String?` | `timeZone` (IANA name) | null → user's default |
| `allDay` | `bool` | `allDay` | false |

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

### Recurrence keeps UTC

Monthly and yearly occurrences are rebuilt from date fields rather than by
adding a fixed duration. That rebuild preserves the template's UTC-ness: using
the plain `DateTime(...)` constructor reinterpreted each occurrence in the
*device's* zone, shifting every monthly/yearly occurrence after the first by the
device's UTC offset. All-day events exposed this most visibly (it moved them onto
the previous date anywhere west of Greenwich), but timed events were shifted too.

### Expansion guards

Two caps, both safety valves rather than product rules:

- `DurationConstants.maxSpanDays` (366) bounds one occurrence, so a mistyped end
  date cannot ask the calendar to paint tens of thousands of cells.
- `DurationConstants.maxExpandedDayEntries` (2000) bounds one event across *all*
  its occurrences. A daily-recurring event that also spans a month would
  otherwise generate ~11,000 entries.

## All-day events

**An all-day event is a floating calendar date, not an instant.** Christmas is
Dec 25 for everyone, wherever they are. So an all-day event is stored as:

- `allDay: true`
- `time` = **midnight UTC** of its first date
- `duration` = a **whole number of days** (end exclusive, as for timed events)

and its dates are read straight off the UTC value, never through `timeZone`.
Every viewer therefore sees the same dates. This is also how Google Calendar
models all-day events (`start.date`/`end.date`, no zone), so the mirror maps
them across unchanged.

Why not "midnight in the event's zone"? Because that is an instant, and an
instant lands on different dates for different viewers. A Dec 25 holiday stored
as midnight in New York would show on Dec 24 for anyone further west, and on
the wrong date for anyone whose default zone differs from the author's.
`timeZone` is still recorded (it keeps the authored zone if the event is later
switched back to timed) but is ignored for placement.

Build all-day values with `AllDayDates` (`ts_domain`), not by hand:

- `AllDayDates.start(date)` → midnight UTC of the date's own y/m/d
- `AllDayDates.duration(days)` → `days × 24h` (never less than one day)
- `AllDayDates.dayCount(first, last)` → inclusive count of dates

and read them via `EventX.firstDay`, `EventX.lastDay` (inclusive) and
`EventX.allDayCount`. `spannedDays` returns an all-day event's dates without
consulting any zone. A malformed part-day duration from another client rounds
*up*, so the event still covers the date it touches.

UTC has no daylight saving, so "N days" is always exactly N × 24h; the
DST-gap reasoning above for timed multi-day events does not apply.

The backend enforces the shape: an all-day event whose `time` is not
`00:00:00Z` or whose `durationMinutes` is not a multiple of 1440 is rejected
with 400.

## UI

- **Profile → Default Time Zone** opens a searchable picker over ~50 curated
  zones (`TimeZoneConstants.commonZones`), matching on IANA name, friendly name
  and current UTC offset, so "york", "america/new" and "-05:00" all find US
  Eastern. Any zone already chosen is folded into the list so a value set
  elsewhere is never dropped.
- **New/Edit event → All-day event** hides the time, duration and zone fields
  and shows "Same date in every time zone" instead. With **Multi-day** also on
  it asks for an end *date* only, and the summary is a plain day count ("3
  days"). Editing an all-day event reopens it on its stored dates — reading
  them through the event's zone would show the previous day west of Greenwich.
  Switching all-day off lands on an ordinary one-hour event (or, for a span,
  restores an end time).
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
  from the middle of a trip still says what it belongs to. An all-day event
  reads "All day" in place of a time, shows no length, and its range ends on
  its last date rather than the exclusive midnight after it.
- **Copy to date** moves an all-day event to the target date as an all-day
  event; a timed event keeps its wall-clock time in its own zone.

## Backend

The squishygoose `feat/event-time-fields` branch adds all three fields to the
Django `Event` model (migration `0006_event_duration_time_zone_all_day`):

| Column | Type | Validation |
|---|---|---|
| `duration_minutes` | positive int, default 60 | 5 – 525600 (365 days), matching `DurationConstants` |
| `time_zone` | varchar(64), nullable | must be a known IANA name; `""` rejected |
| `all_day` | bool, default false | `time` must be 00:00:00 UTC and duration whole days |

Existing rows take the defaults — 60 minutes, `time_zone` null ("unknown,
inherit the viewer's default"; guessing would be worse), not all-day — so no
backfill is needed. The all-day checks run against the event *as it will be
saved*, so a `PATCH` sending only `allDay: true` is validated against the stored
`time` and duration. The fields are additive with defaults, so older clients
keep working and the API stays at `v1`.

Until that branch is deployed, the live API still drops all three fields, and
an all-day event created against it comes back as a one-hour timed event at
midnight UTC after the next poll.

## Known limitations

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
cd packages/ts_domain && flutter test   # duration/timeZone/allDay serialisation, day spans
cd packages/ts_state  && flutter test   # default-zone preference, multi-day + all-day expansion
cd packages/ts_ui     && flutter test   # duration, multi-day and all-day form controls
cd packages/ts_data   && flutter test   # Google mapping, incl. all-day date form

# backend (squishygoose)
docker compose exec web pytest apps/timeshare/tests/test_event_time_fields.py
```
