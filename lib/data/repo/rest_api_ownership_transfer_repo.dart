// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/data/models/ownership_transfer/ownership_transfer_request.dart';
import 'package:timeshare/data/repo/mixins/polling_mixin.dart';
import 'package:timeshare/data/repo/ownership_transfer_repo.dart';
import 'package:timeshare/data/services/api_client.dart';
import 'package:timeshare/utils/json_utils.dart';

/// REST API implementation of [OwnershipTransferRepository].
///
/// Designed to work with a Django REST Framework backend.
/// Uses polling for stream-based watch methods since REST doesn't support
/// real-time updates natively.
class RestApiOwnershipTransferRepository
    with PollingMixin
    implements OwnershipTransferRepository {
  final ApiClient _client;
  final Duration _pollIntervalOverride;

  RestApiOwnershipTransferRepository({
    required ApiClient client,
    Duration pollInterval = AppDurations.pollingInterval,
  })  : _client = client,
        _pollIntervalOverride = pollInterval;

  @override
  Duration get pollInterval => _pollIntervalOverride;

  @override
  Future<List<OwnershipTransferRequest>> getIncomingTransfers() async {
    final response = await _client.get('/api/v1/timeshare/ownership-transfers/incoming/');
    return parseJsonList(response.body, OwnershipTransferRequest.fromJson);
  }

  @override
  Future<List<OwnershipTransferRequest>> getSentTransfers() async {
    final response = await _client.get('/api/v1/timeshare/ownership-transfers/sent/');
    return parseJsonList(response.body, OwnershipTransferRequest.fromJson);
  }

  @override
  Future<OwnershipTransferRequest> requestTransfer(
    String calendarId,
    String toUid,
  ) async {
    // Note: Backend uses camelCase JSON (djangorestframework-camel-case)
    final response = await _client.post(
      '/api/v1/timeshare/ownership-transfers/',
      body: jsonEncode({
        'calendarId': calendarId,
        'toUid': toUid,
      }),
    );
    return OwnershipTransferRequest.fromJson(jsonDecode(response.body));
  }

  @override
  Future<void> acceptTransfer(String requestId) async {
    await _client.post('/api/v1/timeshare/ownership-transfers/$requestId/accept/');
  }

  @override
  Future<void> declineTransfer(String requestId) async {
    await _client.post('/api/v1/timeshare/ownership-transfers/$requestId/decline/');
  }

  @override
  Future<void> cancelTransfer(String requestId) async {
    await _client.delete('/api/v1/timeshare/ownership-transfers/$requestId/');
  }

  @override
  Stream<List<OwnershipTransferRequest>> watchIncomingTransfers() {
    return createPollingStream(
      fetchData: getIncomingTransfers,
      errorLogMessage: 'Ownership transfers polling error (continuing)',
    );
  }
}
