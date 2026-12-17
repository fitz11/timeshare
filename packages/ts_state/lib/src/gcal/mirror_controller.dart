// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_data/ts_data.dart';
import '../cal/calendar_stream_providers.dart';
import '../cal/repository_providers.dart';
import 'google_mirror_providers.dart';

const _tag = 'MirrorController';

/// UI-facing state of the Google mirror: the per-calendar links plus a flag for
/// whichever pass is in flight.
class MirrorState {
  /// Links keyed by Timeshare calendar id. Absent means "not mirrored".
  final Map<String, GoogleCalendarLink> links;

  /// True while a reconcile or provisioning call is running.
  final bool busy;

  /// Message from the most recent failure, cleared on the next success.
  final String? error;

  const MirrorState({
    this.links = const {},
    this.busy = false,
    this.error,
  });

  MirrorState copyWith({
    Map<String, GoogleCalendarLink>? links,
    bool? busy,
    String? error,
    bool clearError = false,
  }) =>
      MirrorState(
        links: links ?? this.links,
        busy: busy ?? this.busy,
        error: clearError ? null : (error ?? this.error),
      );

  /// Whether [calendarId] is opted into mirroring.
  bool isMirrored(String calendarId) => links.containsKey(calendarId);

  MirrorStatus statusFor(String calendarId) =>
      links[calendarId]?.status ?? MirrorStatus.off;
}

/// Drives Google Calendar mirroring from the UI.
///
/// Mirroring is strictly a *follower* of Timeshare state: it never writes back
/// to the Timeshare API, and a failed pass never fails the Timeshare operation
/// that triggered it. Every method here therefore swallows [MirrorException]
/// into [MirrorState.error] rather than throwing — the opposite of
/// `CalendarMutations`, whose throws the UI must surface.
class MirrorController extends Notifier<MirrorState> {
  final AppLogger _logger = AppLogger();

  GoogleMirrorRepository get _repo =>
      ref.read(googleMirrorRepositoryProvider);
  GoogleAuthService get _auth => ref.read(googleAuthServiceProvider);
  CalendarRepository get _calendars => ref.read(calendarRepositoryProvider);

  @override
  MirrorState build() {
    ref.keepAlive();
    return const MirrorState();
  }

  /// Restores stored links and the Google grant on app start.
  Future<void> restore() async {
    await _auth.loadStoredCredential();
    state = state.copyWith(links: await _links());
  }

  /// Connects a Google account, then provisions anything already opted in.
  Future<void> connectGoogleAccount() async {
    await _guard(() async {
      await _auth.connect();
    });
  }

  /// Disconnects the Google account. Local links are kept so re-connecting
  /// resumes the same mirrors rather than creating duplicate calendars.
  Future<void> disconnectGoogleAccount() async {
    await _guard(() => _auth.disconnect());
  }

  /// Turns mirroring on for [calendar] and performs the first full sync.
  Future<void> enableMirror(Calendar calendar) async {
    await _guard(() async {
      await _repo.enableMirror(calendar);
      await _reconcile(calendar);
    });
  }

  /// Turns mirroring off, deleting the Google calendar unless asked otherwise.
  Future<void> disableMirror(String calendarId, {bool deleteRemote = true}) async {
    await _guard(() async {
      await _repo.disableMirror(calendarId, deleteRemote: deleteRemote);
    });
  }

  /// Re-syncs a single mirrored calendar.
  Future<void> syncCalendar(Calendar calendar) async {
    if (!state.isMirrored(calendar.id)) return;
    await _guard(() => _reconcile(calendar));
  }

  /// Re-syncs every mirrored calendar.
  ///
  /// Calendars are reconciled one at a time rather than concurrently: Google's
  /// per-user write quota is the binding constraint here, and serialising keeps
  /// a user with many mirrors from tripping it in a burst.
  ///
  /// Set [force] for a user-initiated sync, which ignores the auto-sync
  /// throttle and any pass already in flight.
  Future<void> syncAll(List<Calendar> calendars, {bool force = false}) async {
    if (!_auth.isConnected) return;
    // Guard re-entry: the calendar stream ticks every 30s, and a pass that
    // outlives one tick would otherwise be joined by a second one racing it
    // over the same Google calendar.
    if (!force && (state.busy || !_autoSyncDue())) return;

    _lastAutoSync = DateTime.now();
    await _guard(() async {
      for (final calendar in calendars.where((c) => state.isMirrored(c.id))) {
        await _reconcile(calendar);
      }
    });
  }

  DateTime? _lastAutoSync;

  bool _autoSyncDue() {
    final last = _lastAutoSync;
    return last == null ||
        DateTime.now().difference(last) >= GcalConstants.autoSyncInterval;
  }

  /// Drops all local mirror state, for sign-out. The user's Google calendars
  /// are deliberately left alone — they are not ours to delete.
  Future<void> forgetAll() async {
    await _repo.forgetAll();
    state = const MirrorState();
  }

  Future<void> _reconcile(Calendar calendar) async {
    final events = await _calendars.getEventsForCalendar(calendar.id);
    final result = await _repo.reconcile(calendar: calendar, events: events);
    state = state.copyWith(links: await _links());
    if (result.hasChanges) {
      _logger.info(
        'Mirrored ${calendar.id}: +${result.created} '
        '~${result.updated} -${result.deleted}',
        tag: _tag,
      );
    }
  }

  /// Runs [action] with the busy flag set, converting a mirror failure into
  /// displayable state instead of an exception.
  Future<void> _guard(Future<void> Function() action) async {
    state = state.copyWith(busy: true, clearError: true);

    String? error;
    try {
      await action();
    } on MirrorException catch (e) {
      _logger.warning('Mirror failed: ${e.message}', tag: _tag);
      error = e.message;
    } catch (e) {
      _logger.warning('Mirror failed unexpectedly: $e', tag: _tag);
      error = 'Google Calendar sync failed.';
    }

    // Re-read the links on *both* paths. The repository stamps per-calendar
    // status onto the link when a pass fails as well as when it succeeds, so
    // refreshing only after success would leave a failed calendar still
    // showing "synced" in the UI.
    state = MirrorState(links: await _links(), busy: false, error: error);
  }

  /// Loads the persisted links, falling back to the current snapshot if local
  /// storage itself is unavailable — a failure to *read* the mirror config is
  /// not worth blanking the user's toggles over.
  Future<Map<String, GoogleCalendarLink>> _links() async {
    try {
      return await _repo.loadLinks();
    } catch (e) {
      _logger.warning('Could not read mirror links: $e', tag: _tag);
      return state.links;
    }
  }
}

final mirrorControllerProvider =
    NotifierProvider<MirrorController, MirrorState>(MirrorController.new);

/// Mirror status for one calendar, for per-calendar UI toggles.
final mirrorStatusProvider = Provider.family<MirrorStatus, String>(
  (ref, calendarId) =>
      ref.watch(mirrorControllerProvider).statusFor(calendarId),
);

/// Re-syncs every mirrored calendar whenever the calendar list settles.
///
/// Watching the calendar stream rather than hooking each mutation keeps the
/// mirror out of the write path entirely: a Google outage can never make a
/// Timeshare edit fail, and the reconcile is idempotent, so an extra pass is
/// only ever a wasted list call. `syncAll` throttles itself to
/// [GcalConstants.autoSyncInterval], so the 30s calendar poll does not become a
/// 30s Google poll.
///
/// Watched by the app shell; nothing else needs to observe it. Inert in builds
/// where [googleMirrorEnabledProvider] is off, so a credential left in secure
/// storage by a development session can never start syncing.
final mirrorAutoSyncProvider = Provider<void>((ref) {
  if (!ref.watch(googleMirrorEnabledProvider)) return;
  if (!ref.watch(googleAccountConnectedProvider)) return;

  final calendars = ref.watch(calendarsProvider).value;
  if (calendars == null || calendars.isEmpty) return;

  // Start the pass just after this build, not during it: syncAll marks the
  // controller busy synchronously, and Riverpod forbids a provider from
  // modifying another while it is being built.
  final controller = ref.read(mirrorControllerProvider.notifier);
  Future.microtask(() => controller.syncAll(calendars));
});
