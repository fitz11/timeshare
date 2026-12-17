# timeshare

A simple calendar sharing app. Designed to be easier to edit than others. Built with Flutter and Riverpod.

## Development

### Prerequisites

- Flutter SDK (3.50.3+; CI pins 3.50.3)
- Dart SDK (3.14.0+, bundled with Flutter)
- For Android builds: JDK 17+ (Gradle 9.5 / AGP 9.3)

### Workspace layout

This repo is a [Dart pub workspace](https://dart.dev/tools/pub/workspaces). The
runnable Flutter app lives in `app/`; reusable code is split into layered
packages under `packages/`:

```
app/                     the Flutter application (composition root + platforms)
packages/ts_core         constants, config, logging, pure utils        (leaf)
packages/ts_domain       models, converters, enums, exceptions         -> ts_core
packages/ts_data         services + repositories                       -> core, domain
packages/ts_state        Riverpod providers                            -> core, domain, data
packages/ts_ui           adaptive/responsive/theme/widgets/features     -> core..state
packages/ts_test_support shared test fixtures and mocks (dev only)
```

Each package exposes a single barrel, `lib/<name>.dart`. **Cross-package imports
must go through that barrel** (`package:ts_core/ts_core.dart`); imports within a
package use relative paths. This rule is enforced by the `implementation_imports`
lint. Tests may import barrels or, for their own package, relative `src/` paths.

### Setup

```bash
# Install dependencies for every workspace member (run at the repo root)
flutter pub get

# Run code generators (freezed, json_serializable live in ts_domain)
cd packages/ts_domain && dart run build_runner build --delete-conflicting-outputs

# Run the app (from the app/ member)
cd app && flutter run

# Run in mock mode (no backend required)
./scripts/run-mock.sh

# Analyze the whole workspace (run at the repo root)
dart analyze

# Run tests for a given package
cd packages/ts_domain && flutter test

# Generate API documentation (from the app/ member)
cd app && dart doc

# View docs locally (requires dhttpd)
dart pub global activate dhttpd
dart pub global run dhttpd --path app/doc/api
```

### Environment Configuration

The app targets three environments, selected via `--dart-define=ENV=<env>`:

| Environment | API Base URL |
|-------------|-------------|
| `dev` | `http://localhost:8000` |
| `staging` | `https://staging.squishygoose.dev` |
| `prod` | `https://squishygoose.dev` |

For release builds and deployment, see [BUILD.md](BUILD.md).

## Table of Contents

<!--toc:start-->
- [Development](#development)
- [Usage](#usage)
  - [Authentication and Security](#authentication-and-security)
  - [Making a Calendar](#making-a-calendar)
  - [Making and Modifying Events](#making-and-modifying-events)
  - [Viewing Events](#viewing-events)
  - [Sharing Events](#sharing-events)
  - [Friend Requests](#friend-requests)
  - [Ownership Transfer](#ownership-transfer)
- [Architecture](#architecture)
- [Licensing](#licensing)
<!--toc:end-->

## Usage

### Authentication and Security

> **Important:** Your calendar data is **not end-to-end encrypted**. Do not store highly sensitive information (medical details, financial data, confidential business information) in this app.

The app uses OAuth2 Bearer token authentication with automatic token refresh. Credentials (access token, refresh token) are persisted in platform-native secure storage.

For complete security and privacy details, see [SECURITY.md](SECURITY.md) and [PRIVACY_POLICY.md](PRIVACY_POLICY.md).

### Account Management

- The Profile page lets you update your display name, email, and password.

- You can permanently delete your account from the Profile page (a typed
confirmation is required). This deletes your account and the calendars you
own, and cannot be undone.

### Making a Calendar

- The UI is pretty expressive, and making a calendar should be pretty self
explanatory. Once made, you are now the OWNER of the calendar, and as such
can delete it, or choose to share it with anyone you have added as a friend
in the app. Currently, the only rights an OWNER has over a SHARED USER is the
ability to delete a calendar. Once shared, a calendar can be shared by users
you have shared the calendar with, and events can be added and/or deleted
by any users who can see it.

### Making and Modifying Events

- Events are the lifeblood of a calendar. Otherwise, what's the point?
The core functionality of an event is the calendar markers. Currently, the
app supports showing up to 4 markers per calendar day. They can be a range of
colors and shapes, and this is to make them easy to visually identify for the
user.

- The key utility of this calendar is the ability to quickly repeat events on
custom days. This makes sense for people with irregular work schedules
(namely, nurses and other healthcare professionals). To use this, simply select
the event you wish to copy in the list below the calendar. The event and
calendar header should be colored blue. Then, simply select a date to copy the
event to that day. Easy! The event will be saved under the same calendar it
was copied from.

- To exit copy mode, simply tap the calendar header to return to normal mode.

- To delete an event, simply swipe left on the event listing to remove it from
the database.

### Viewing Events

- First, select which calendars you want to superimpose on your calendar view.
To do this, select the top right filter icon to bring up a menu of calendars
available to you, and check or uncheck which calendars you would like to see.
All events from these calendars will be superimposed on your view, creating a
composite view of your planned events.

- To filter events which are today or after, there is a filter setting in the
editing drawer of the app. Simply toggle the setting to enable/disable viewing
events before or after today.

- To filter by date, simply select the day you wish to view in your calendar.
No extra steps required. To undo this filter, select the calendar header.

### Sharing Events

- First, add the user you wish to share a calendar of events with. Search the
user by typing in their email address (requires 5 characters to search) and
add them as a friend.

- Then, while still on the friends list page, tap the share icon, and toggle
which calendar you want to share with them. The calendar will be automagically
shared, and all events you have shared will be visible to them. Voila!

- This can be easily undone, by simply toggling the option to share the
calendar with whomever you have shared it with.

### Friend Requests

- When you search for a user and send a friend request, they have 30 days to
accept or decline. Pending requests are visible in the Friends section.

- Once accepted, you can share calendars with them. If declined or expired,
you can send a new request.

### Ownership Transfer

- Calendar owners can transfer ownership to any user the calendar is shared
with. Navigate to the calendar's admin page and select "Transfer Ownership."

- The recipient must accept the transfer request. Once accepted, they become
the new owner with full control over the calendar.

- Pending transfers can be cancelled by the current owner before acceptance.

## Architecture

```
REST API ↔ Repositories ↔ Riverpod Providers ↔ UI (ConsumerWidgets)
```

### Layers

Each layer is its own package (see [Workspace layout](#workspace-layout)); the
dependency arrows only ever point downward.

- **REST API Backend**: Django backend with OAuth2 token authentication over HTTPS
- **ts_core** (`packages/ts_core/`): Constants, config, logging, and pure utilities. The leaf package — depends on nothing else in the workspace.
- **ts_domain** (`packages/ts_domain/`): Freezed models, JSON converters, enums, and exceptions.
- **ts_data** (`packages/ts_data/`): Auth and the HTTP client plus the repositories. The HTTP client is the single choke point for all API calls — it injects the bearer token, refreshes and retries once on a 401, and records API timing/rate metrics. Repositories are a stateless data access layer using jitter-based polling for stream simulation.
- **ts_state** (`packages/ts_state/`): [Riverpod](https://riverpod.dev/) providers for state management, caching, and optimistic updates.
- **ts_ui** (`packages/ts_ui/`): ConsumerWidgets that react to provider state changes. Adaptive (cross-platform) and responsive layout system.

### Key Models

- **Calendar**: Owner, shared users, name, and version for conflict detection (events are stored and fetched per-calendar, not embedded)
- **Event**: Name, date/time, color, shape, recurrence settings
- **AppUser**: User profile with friends list
- **FriendRequest**: Request with 30-day expiration
- **OwnershipTransferRequest**: Transfer calendar ownership between users

### Documentation

- **Flutter client**: Run `dart doc` from `app/` to generate API docs (output: `app/doc/api/`)
- **REST API**: See [TIMESHARE_API_REFERENCE.md](TIMESHARE_API_REFERENCE.md)

## Licensing

- This project is licensed under the GNU Affero General Public License v3.0
(AGPLv3). It is free to use, and you can certainly use this framework to host
your own backend using this software. I would be crushed emotionally if you
made a fortune off of my stuff, so you just have to cite my work please.

- Any questions, issues, or concerns can be directed to
[DFitzsimmons11@protonmail.com]
