// SPDX-License-Identifier: AGPL-3.0-or-later

/// Why a Google Calendar mirror pass failed.
enum MirrorFailure {
  /// No Google account is connected, or the stored grant was revoked.
  notAuthorized,

  /// Google rejected the request for quota or rate-limit reasons.
  rateLimited,

  /// The mirrored Google calendar was deleted out from under us.
  calendarMissing,

  /// Anything else (network, 5xx, malformed response).
  transport,
}

/// Raised when mirroring to Google Calendar cannot proceed.
///
/// Kept separate from `ApiException` because it refers to the *Google* API, not
/// the Timeshare backend: a mirror failure must never be surfaced as a
/// Timeshare outage, and must never fail the underlying Timeshare write.
class MirrorException implements Exception {
  final MirrorFailure failure;
  final String message;

  /// HTTP status from the Google API, when the failure came from a response.
  final int? statusCode;

  const MirrorException({
    required this.failure,
    required this.message,
    this.statusCode,
  });

  /// Whether retrying the same pass later is likely to succeed.
  bool get isRetryable =>
      failure == MirrorFailure.rateLimited || failure == MirrorFailure.transport;

  /// Whether the user must re-connect their Google account to recover.
  bool get requiresReauth => failure == MirrorFailure.notAuthorized;

  @override
  String toString() => 'MirrorException(${failure.name}): $message';
}
