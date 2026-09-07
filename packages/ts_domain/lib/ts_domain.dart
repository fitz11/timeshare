// SPDX-License-Identifier: AGPL-3.0-or-later

/// Barrel for the `ts_domain` package. Public API is re-exported here;
/// all cross-package imports must go through this file.
library;

export 'src/converters/color_converter.dart';
export 'src/converters/duration_converter.dart';
export 'src/converters/set_converter.dart';
export 'src/converters/shape_converter.dart';
export 'src/converters/timestamp_converter.dart';
export 'src/enums.dart';
export 'src/event_shapes.dart';
export 'src/exceptions/conflict_exception.dart';
export 'src/exceptions/email_not_verified_exception.dart';
export 'src/exceptions/mirror_exception.dart';
export 'src/models/calendar/calendar.dart';
export 'src/models/event/event.dart';
export 'src/models/event/event_recurrence.dart';
export 'src/models/friend_request/friend_request.dart';
export 'src/models/gcal/google_calendar_link.dart';
export 'src/models/gcal/mirror_status.dart';
export 'src/models/gcal/mirror_sync_result.dart';
export 'src/models/ownership_transfer/ownership_transfer_request.dart';
export 'src/models/user/app_user.dart';
