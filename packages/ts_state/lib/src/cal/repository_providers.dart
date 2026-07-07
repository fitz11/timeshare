// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ts_data/ts_data.dart';
import '../auth/auth_providers.dart';
import '../config/config_providers.dart';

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
