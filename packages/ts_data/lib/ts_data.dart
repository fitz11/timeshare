// SPDX-License-Identifier: AGPL-3.0-or-later

/// Barrel for the `ts_data` package. Public API is re-exported here;
/// all cross-package imports must go through this file.
library;

export 'src/repo/calendar_repo.dart';
export 'src/repo/friend_request_repo.dart';
export 'src/repo/gcal/gcal_event_mapper.dart';
export 'src/repo/gcal/google_calendar_mirror_repo.dart';
export 'src/repo/gcal/google_mirror_repo.dart';
export 'src/repo/gcal/mirror_link_store.dart';
export 'src/repo/mixins/polling_mixin.dart';
export 'src/repo/ownership_transfer_repo.dart';
export 'src/repo/rest_api_friend_request_repo.dart';
export 'src/repo/rest_api_ownership_transfer_repo.dart';
export 'src/repo/rest_api_repo.dart';
export 'src/repo/rest_api_user_repo.dart';
export 'src/repo/user_repo_interface.dart';
export 'src/services/api_client.dart';
export 'src/services/auth_service.dart';
export 'src/services/flutter_secure_storage_impl.dart';
export 'src/services/gcal/google_auth_service.dart';
export 'src/services/gcal/google_calendar_api.dart';
export 'src/services/gcal/http_google_calendar_api.dart';
export 'src/services/gcal/in_memory_google_calendar_api.dart';
export 'src/services/preferences/user_preferences.dart';
export 'src/services/rest_api_auth_service.dart';
