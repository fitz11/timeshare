// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_state/ts_state.dart';

/// Profile-page card for connecting a Google account and choosing which
/// calendars mirror into it.
///
/// Mirroring is opt-in per calendar and one-way, so the copy here is explicit
/// about both: users who expect a two-way sync would otherwise lose edits made
/// on the Google side.
class GoogleMirrorCard extends ConsumerWidget {
  const GoogleMirrorCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final mirror = ref.watch(mirrorControllerProvider);
    final connected = ref.watch(googleAccountConnectedProvider);
    final email = ref.watch(googleAccountEmailProvider);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Google Calendar',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              connected ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
              color: connected ? colorScheme.primary : colorScheme.outline,
            ),
            title: Text(connected ? 'Connected' : 'Not connected'),
            subtitle: Text(
              connected
                  ? (email ?? 'Mirroring events to your Google account')
                  : 'Mirror your calendars into Google Calendar',
            ),
            trailing: mirror.busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : TextButton(
                    onPressed: () => _toggleConnection(ref, connected),
                    child: Text(connected ? 'Disconnect' : 'Connect'),
                  ),
          ),
          if (mirror.error != null) _ErrorRow(message: mirror.error!),
          if (connected) ...[
            const Divider(height: 1, indent: 56),
            _MirroredCalendarList(state: mirror),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Text(
              'Mirroring is one-way. Each calendar gets its own Google '
              'subcalendar, and changes made in Google are not synced back.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleConnection(WidgetRef ref, bool connected) {
    final controller = ref.read(mirrorControllerProvider.notifier);
    if (connected) {
      controller.disconnectGoogleAccount();
    } else {
      controller.connectGoogleAccount();
    }
  }
}

class _ErrorRow extends StatelessWidget {
  final String message;
  const _ErrorRow({required this.message});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: colorScheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

/// One switch per Timeshare calendar the user can see.
class _MirroredCalendarList extends ConsumerWidget {
  final MirrorState state;
  const _MirroredCalendarList({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendarsAsync = ref.watch(calendarsProvider);

    return calendarsAsync.when(
      loading: () => const ListTile(title: Text('Loading calendars…')),
      error: (_, _) => const ListTile(title: Text('Could not load calendars')),
      data: (calendars) {
        if (calendars.isEmpty) {
          return const ListTile(
            title: Text('No calendars to mirror yet'),
          );
        }
        return Column(
          children: [
            for (final calendar in calendars)
              _MirrorSwitch(
                calendar: calendar,
                enabled: state.isMirrored(calendar.id),
                status: state.statusFor(calendar.id),
                busy: state.busy,
              ),
          ],
        );
      },
    );
  }
}

class _MirrorSwitch extends ConsumerWidget {
  final Calendar calendar;
  final bool enabled;
  final MirrorStatus status;
  final bool busy;

  const _MirrorSwitch({
    required this.calendar,
    required this.enabled,
    required this.status,
    required this.busy,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SwitchListTile(
      title: Text(calendar.name),
      subtitle: Text(_statusLabel(context)),
      value: enabled,
      onChanged: busy ? null : (value) => _onChanged(ref, value),
      secondary: const Icon(Icons.calendar_month_outlined),
    );
  }

  void _onChanged(WidgetRef ref, bool value) {
    final controller = ref.read(mirrorControllerProvider.notifier);
    if (value) {
      controller.enableMirror(calendar);
    } else {
      controller.disableMirror(calendar.id);
    }
  }

  String _statusLabel(BuildContext context) => switch (status) {
        MirrorStatus.off => 'Not mirrored',
        MirrorStatus.pending => 'Waiting for first sync',
        MirrorStatus.syncing => 'Syncing…',
        MirrorStatus.synced => 'Mirrored to Google',
        MirrorStatus.error => 'Last sync failed',
      };
}
