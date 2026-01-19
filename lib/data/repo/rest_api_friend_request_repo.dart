// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/data/models/friend_request/friend_request.dart';
import 'package:timeshare/data/repo/friend_request_repo.dart';
import 'package:timeshare/data/repo/mixins/polling_mixin.dart';
import 'package:timeshare/data/services/api_client.dart';
import 'package:timeshare/utils/json_utils.dart';

/// REST API implementation of [FriendRequestRepository].
///
/// Designed to work with a Django REST Framework backend.
/// Uses polling for stream-based watch methods since REST doesn't support
/// real-time updates natively.
class RestApiFriendRequestRepository
    with PollingMixin
    implements FriendRequestRepository {
  final ApiClient _client;
  final Duration _pollIntervalOverride;

  RestApiFriendRequestRepository({
    required ApiClient client,
    Duration pollInterval = AppDurations.pollingInterval,
  })  : _client = client,
        _pollIntervalOverride = pollInterval;

  @override
  Duration get pollInterval => _pollIntervalOverride;

  @override
  Future<List<FriendRequest>> getIncomingRequests() async {
    final response = await _client.get('/api/v1/timeshare/friend-requests/incoming/');
    return parseJsonList(response.body, FriendRequest.fromJson);
  }

  @override
  Future<List<FriendRequest>> getSentRequests() async {
    final response = await _client.get('/api/v1/timeshare/friend-requests/sent/');
    return parseJsonList(response.body, FriendRequest.fromJson);
  }

  @override
  Future<FriendRequest> sendRequest(String targetUid) async {
    // Note: Backend uses camelCase JSON (djangorestframework-camel-case)
    final response = await _client.post(
      '/api/v1/timeshare/friend-requests/',
      body: jsonEncode({'toUid': targetUid}),
    );
    return FriendRequest.fromJson(jsonDecode(response.body));
  }

  @override
  Future<void> acceptRequest(String requestId) async {
    await _client.post('/api/v1/timeshare/friend-requests/$requestId/accept/');
  }

  @override
  Future<void> declineRequest(String requestId) async {
    await _client.post('/api/v1/timeshare/friend-requests/$requestId/decline/');
  }

  @override
  Future<void> cancelRequest(String requestId) async {
    await _client.delete('/api/v1/timeshare/friend-requests/$requestId/');
  }

  @override
  Stream<List<FriendRequest>> watchIncomingRequests() {
    return createPollingStream(
      fetchData: getIncomingRequests,
      errorLogMessage: 'Friend requests polling error (continuing)',
    );
  }
}
