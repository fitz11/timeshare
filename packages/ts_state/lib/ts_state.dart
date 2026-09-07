// SPDX-License-Identifier: AGPL-3.0-or-later

/// Barrel for the `ts_state` package. Public API is re-exported here;
/// all cross-package imports must go through this file.
library;

export 'src/auth/auth_providers.dart';
export 'src/cal/cal_providers.dart';
export 'src/cal/calendar_mutations.dart';
export 'src/cal/calendar_stream_providers.dart';
export 'src/cal/events_providers.dart';
export 'src/cal/events_stream_providers.dart';
export 'src/cal/lookup_providers.dart';
export 'src/cal/optimistic_providers.dart';
export 'src/cal/repository_providers.dart';
export 'src/cal/selection_providers.dart';
export 'src/cal/ui_state_providers.dart';
export 'src/config/app_info_provider.dart';
export 'src/config/config_providers.dart';
export 'src/friend_request/friend_request_providers.dart';
export 'src/gcal/google_mirror_providers.dart';
export 'src/gcal/mirror_controller.dart';
export 'src/nav/nav_providers.dart';
export 'src/ownership_transfer/ownership_transfer_providers.dart';
export 'src/shared/optimistic_merger.dart';
export 'src/shared/optimistic_notifier.dart';
export 'src/user/preferences_providers.dart';
export 'src/user/user_providers.dart';
