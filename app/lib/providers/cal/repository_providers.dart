// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeshare/data/repo/calendar_repo.dart';
import 'package:timeshare/data/repo/rest_api_repo.dart';
import 'package:timeshare/data/services/api_client.dart';
import 'package:timeshare/providers/auth/auth_providers.dart';
import 'package:timeshare/providers/config/config_providers.dart';

/// Calendar repository provider - uses the REST API.
///
/// Per-request timing and API-rate tracking live in [HttpApiClient], so the
/// repository itself stays a thin, undecorated data-access layer.
final calendarRepositoryProvider = Provider<CalendarRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  final authService = ref.watch(authServiceProvider);
  final apiClient = HttpApiClient(
    baseUrl: config.apiBaseUrl,
    getAccessToken: () => authService.accessToken,
    onRefresh: authService.refreshAccessToken,
  );
  return RestApiRepository(client: apiClient);
});
