# Google Calendar Mirroring — Scope & Prototype

Status: **working prototype, opt-in per calendar; not production-ready.**
See [Gaps](#4-gaps-between-the-prototype-and-shippable) for what is missing.

Mirror each shared Timeshare calendar into its own *secondary* Google calendar
("subcalendar") in the user's Google account, so Timeshare events show up
alongside the rest of their life without leaving Timeshare.

---

## 1. Product shape

| Decision | Choice | Why |
|---|---|---|
| Direction | **One-way**, Timeshare → Google | Two-way needs conflict resolution against Timeshare's `version` optimistic locking, plus a mapping for Google fields Timeshare cannot represent. Roughly triples the work; see [§7](#7-what-two-way-sync-would-add). |
| Granularity | One Google secondary calendar per mirrored Timeshare calendar | Users get per-calendar colour/visibility toggles in Google for free, and the whole mirror is removable by deleting one calendar. Never touches their primary calendar. |
| Opt-in | Per calendar, off by default | Mirroring a shared calendar copies other people's events into a third-party account. That should be a deliberate act, not a default. |
| Scope of the grant | `calendar.app.created` | Restricts us to calendars this app created — see [§6](#6-oauth-verification-and-compliance). Choosing full `auth/calendar` instead would trigger Google's restricted-scope security assessment. |
| Per user | Each member of a shared calendar mirrors into *their own* Google account | No shared credential, no cross-user data path. A member who opts out is unaffected by one who opts in. |

---

## 2. Architecture

Mirroring is **client-side** in this prototype: the Flutter app holds the Google
grant and talks to the Google Calendar API directly. The Django backend is not
involved and needs no changes to run the prototype.

That is the right call for a prototype and the wrong one long-term — see
[§5](#5-client-side-vs-backend-mirroring). The code is arranged so the move is a
single provider swap: everything above `GoogleMirrorRepository` is unaware of
where the mirroring happens.

```
CalendarRepository ─┐
                    ├─> MirrorController ──> GoogleMirrorRepository ──> GoogleCalendarApi ──> Google
   MirrorLinkStore ─┘        (ts_state)          (ts_data)                 (ts_data)
```

### Added by layer

| Package | Added | Role |
|---|---|---|
| `ts_core` | `constants/gcal.dart` | Scopes, API base URL, extended-property keys, throttle/backoff intervals |
| `ts_domain` | `models/gcal/{google_calendar_link,mirror_status,mirror_sync_result}.dart`, `exceptions/mirror_exception.dart` | Link between a Timeshare calendar and its Google counterpart; typed failure modes |
| `ts_data` | `services/gcal/*` | `GoogleAuthService`, `GoogleCalendarApi` + HTTP impl + in-memory fake |
| `ts_data` | `repo/gcal/*` | `GcalEventMapper`, `MirrorLinkStore`, and the reconcile engine |
| `ts_state` | `gcal/*` | Providers and `MirrorController` |
| `ts_ui` | `features/profile/widgets/google_mirror_card.dart` | Connect/disconnect + per-calendar switches |
| `app` | `main_mock.dart`, `dev/mock_services.dart` | Mock-mode wiring |

`MirrorException` is deliberately **not** an `ApiException`: a Google failure
must never be reported to the user as a Timeshare outage, and must never fail
the Timeshare write that triggered it.

---

## 3. The reconcile algorithm

The core design point. Each pass is a **stateless three-way diff** — it does not
trust any local memory of what it pushed last time.

Every mirrored Google event carries back-pointers in
`extendedProperties.private`:

```
timeshareEventId    = <Timeshare event id>
timeshareCalendarId = <Timeshare calendar id>
timeshareVersion    = <the Event.version that was pushed>
```

A pass lists the Google events matching `timeshareCalendarId` (server-side
filtering via `privateExtendedProperty`), then:

| Local | Remote | Action |
|---|---|---|
| present | absent | insert |
| present | present, `timeshareVersion` differs | update |
| present | present, same `timeshareVersion` | skip |
| absent | present | delete |
| — | duplicate `timeshareEventId` | delete the duplicate |

Three properties fall out of this, all covered by tests:

- **Idempotent.** A second pass over unchanged data issues zero writes.
- **Multi-device safe.** A second device with an empty local cache converges on
  the same state instead of duplicating every event — the failure mode a locally
  cached id map would produce.
- **Self-healing.** A crash between an insert and recording its response leaves a
  duplicate, which the next pass sweeps.

Reusing `Event.version` as the change token is what makes the update check one
integer compare: the Timeshare backend already increments it on every accepted
write for optimistic locking, so it is an exact change token.

**Sync trigger.** `mirrorAutoSyncProvider` (mounted in `HomeScaffold`) watches
the calendar stream rather than hooking individual mutations, keeping the mirror
entirely out of the write path. `syncAll` self-throttles to
`GcalConstants.autoSyncInterval` (5 min) so the 30s calendar poll does not become
a 30s Google poll.

---

## 4. Gaps between the prototype and shippable

Ordered by how much they block a release.

### 4.1 OAuth is stubbed — **blocking**

Until it is replaced, the feature is switched off outside mock mode:
`googleMirrorEnabledProvider` defaults to `false`, which hides the Profile card
and keeps `mirrorAutoSyncProvider` inert, and `main_mock.dart` overrides it to
`true`. Flip the default when real sign-in lands.

`StaticTokenGoogleAuthService` takes a token handed to it (`adoptToken`); it
never runs a consent flow and never refreshes. It exists so the engine can be
driven against the real Google API before platform OAuth setup exists.

Real work: add `google_sign_in` (or an AppAuth PKCE flow for desktop), create
OAuth client IDs per platform, configure redirect URIs and the consent screen,
implement refresh-token rotation, and handle revocation mid-session. Web, iOS,
Android, macOS and Linux each need their own client config; **Linux and Windows
have no first-party Google sign-in plugin**, so those platforms either use a
loopback PKCE flow or ship without the feature.

### 4.2 Duration, timezone and all-day — **client done, backend awaiting deploy**

`Event` now carries a `duration` (serialised as `durationMinutes`) and an IANA
`timeZone`, and the mapper publishes both to Google. Users set a default zone in
their profile and pick a duration in the event dialogs. See
[EVENT_TIME_MODEL.md](EVENT_TIME_MODEL.md).

All-day events are mirrored in Google's date-only form (`start.date`/`end.date`,
exclusive end), with a date-only RRULE `UNTIL` to match.

**The live backend does not persist these fields yet.** Model, serializer,
migration and tests are written on the squishygoose `feat/event-time-fields`
branch; until it is deployed Django drops them, so durations fall back to one
hour, zones to the user's default, and all-day events to timed ones after the
next poll — and the mirror follows.

### 4.3 Recurrence mismatch — **non-blocking, existing inconsistency**

`TIMESHARE_API_REFERENCE.md` documents a `biweekly` recurrence value that the
Dart `EventRecurrence` enum does not have. The mapper covers every enum value,
so nothing is silently dropped *today*, but a `biweekly` event created by
another client would fail to deserialise before mirroring ever sees it. Worth
reconciling the enum with the API either way.

### 4.4 Deletes are only noticed on a full pass — **non-blocking, by design**

Deleting an event in Timeshare removes it from Google at the next reconcile, up
to `autoSyncInterval` later, and only while the app is running. Backend-side
mirroring ([§5](#5-client-side-vs-backend-mirroring)) is the real answer.

### 4.5 Not yet handled

- **Colour and shape** have no Google equivalent, so they are written into the
  event description. Google's per-event `colorId` offers 11 fixed colours and
  could not represent an arbitrary ARGB value.
- **Attendees** are recorded as a count, not as Google attendees. Mapping
  Timeshare uids to email addresses would send calendar invitations to real
  people — a significant product decision, not a mapping detail.
- **Quota/backoff**: `MirrorFailure.rateLimited` is detected and surfaced, but
  there is no retry scheduler. `GcalConstants.rateLimitBackoff` is defined and
  unused.
- **Sign-out leaks mirror state — fix before release.**
  `RestApiAuthService.logout()` deletes its own storage keys individually rather
  than calling `deleteAll()`, so the mirror links *and* the cached Google
  credential survive a sign-out. `MirrorController.forgetAll()` exists and is
  tested but is not wired into the logout path, and it does not clear the
  credential. On a shared device the next user would inherit a connected Google
  account.
- **No batching.** Each event is one HTTP call. Google's batch endpoint would
  cut a 200-event first sync from 200 requests to 4.

---

## 5. Client-side vs backend mirroring

The prototype mirrors from the client. For production, mirroring belongs in the
Django backend:

| | Client-side (prototype) | Backend |
|---|---|---|
| Mirrors while app is closed | No | Yes |
| Quota consumption | Per device | Once per user |
| Google refresh token stored | On every device | Once, server-side |
| Reacts to a shared-calendar edit by another user | Only at next poll | Immediately, on write |
| Backend work | None | OAuth storage, token refresh, worker, per-write hooks |

A user who opts in on their phone and then edits on the web sees the mirror
update only when the phone next runs. That is the honest limit of the client-side
approach, and the reason `GoogleMirrorRepository` is an interface: the backend
version replaces one provider and the UI does not change.

---

## 6. OAuth verification and compliance

Not engineering work, but it gates the release and has the longest lead time.

- **Scope choice matters.** `calendar.app.created` is *sensitive*, not
  *restricted* — it needs Google's standard OAuth verification (brand review,
  privacy policy, demo video; typically days to weeks). The full
  `auth/calendar` scope is *restricted* and additionally requires an annual
  third-party security assessment costing thousands of dollars. Staying on
  `calendar.app.created` is worth real design constraints.
- **Privacy policy must be updated** before submission. `PRIVACY_POLICY.md`
  currently states "All data is stored on our own backend infrastructure" and
  that the app uses no third-party services — statements this feature makes
  false. That is both a verification blocker and a substantive disclosure gap.
- **Google API Services User Data Policy (Limited Use)** applies: calendar data
  may be used only to provide the mirroring feature.
- The consent screen lets users untick individual scopes.
  `GoogleCredential.canMirror` checks the granted scopes for exactly this
  reason — a user can end up authenticated but unable to mirror.

---

## 7. What two-way sync would add

Out of scope, recorded so the decision is not re-litigated later:

- **Conflict resolution** between Google's `etag`/`updated` and Timeshare's
  `version` — two different concurrency models.
- **Change detection**: Google `syncToken` incremental sync, plus push
  notifications (a webhook with a public HTTPS endpoint) to avoid polling. This
  effectively requires the backend implementation.
- **Field loss**: a Google event has no Timeshare shape or colour, no way to
  represent Timeshare's `attendees` as uids, and Google recurrence (RRULE with
  `BYDAY`, `EXDATE`, per-instance overrides) is far richer than
  `EventRecurrence`. Round-tripping loses data in the Google → Timeshare
  direction.

---

## 8. Rough effort to production

Assumes one developer; excludes the Google verification wait, which runs in
parallel and is the long pole.

| Phase | Work | Estimate |
|---|---|---|
| 0 | Prototype (this change) | done |
| 1 | Real OAuth: platform client IDs, consent flow, refresh rotation, revocation | 3–5 days |
| 2 | `Event.duration`, timezone and all-day — Flutter and Django done; deploy the backend branch | deploy only |
| 3 | Robustness: batching, retry/backoff, sign-out wiring, first-sync progress UI | 3–4 days |
| 4 | Privacy policy, consent copy, verification submission | 1–2 days + review wait |
| 5 | *(recommended)* Move mirroring server-side | 2–3 weeks, backend |

Phases 1–4 give a shippable client-side mirror. Phase 5 is what makes it behave
the way users will expect.

---

## 9. Trying the prototype

Mock mode runs the whole feature offline against an in-memory Google API — no
OAuth, no network, no quota:

```bash
./scripts/run-mock.sh
# Profile tab → Google Calendar → Connect → toggle a calendar on
```

Against real Google, supply a token with the `calendar.app.created` scope (from
the OAuth 2.0 Playground) and swap the provider:

```dart
final auth = StaticTokenGoogleAuthService(storage: FlutterSecureStorageImpl());
await auth.adoptToken('<access token>', accountEmail: 'you@example.com');
// then override googleAuthServiceProvider with `auth`
```

Tests:

```bash
cd packages/ts_data  && flutter test test/repo/gcal/
cd packages/ts_state && flutter test test/mirror_controller_test.dart
```
