// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:timeshare/constants/constants.dart';

/// Mixin providing common polling functionality for REST API repositories.
///
/// Provides jitter-based polling to prevent thundering herd problems when
/// multiple clients poll simultaneously.
mixin PollingMixin {
  static final _random = Random();

  /// The polling interval for watch streams.
  Duration get pollInterval => AppDurations.pollingInterval;

  /// Adds random jitter (0-5 seconds) to prevent thundering herd.
  Future<void> addJitter() async {
    await Future<void>.delayed(
      Duration(milliseconds: _random.nextInt(ApiConstants.maxJitterMs)),
    );
  }

  /// Creates a polling stream that fetches data periodically.
  ///
  /// [fetchData] - Function to fetch the current data
  /// [errorLogMessage] - Message to log when polling errors occur
  /// [shouldEmit] - Optional predicate to determine if new data should be emitted
  ///   (defaults to always emitting)
  Stream<T> createPollingStream<T>({
    required Future<T> Function() fetchData,
    required String errorLogMessage,
    bool Function(T? lastValue, T newValue)? shouldEmit,
  }) async* {
    T? lastValue;

    // Initial fetch
    final initial = await fetchData();
    lastValue = initial;
    yield initial;

    // Poll for updates with jitter to prevent synchronized requests
    await for (final _ in Stream.periodic(pollInterval)) {
      await addJitter();
      try {
        final newValue = await fetchData();
        final shouldEmitValue = shouldEmit?.call(lastValue, newValue) ?? true;
        if (shouldEmitValue) {
          lastValue = newValue;
          yield newValue;
        }
      } catch (e) {
        // On error, log and continue polling (don't break stream)
        debugPrint('$errorLogMessage: $e');
      }
    }
  }

  /// Creates a polling stream with change detection.
  ///
  /// Only emits when the data has actually changed (using listEquals for lists).
  Stream<List<T>> createListPollingStream<T>({
    required Future<List<T>> Function() fetchData,
    required String errorLogMessage,
  }) {
    return createPollingStream<List<T>>(
      fetchData: fetchData,
      errorLogMessage: errorLogMessage,
      shouldEmit: (lastValue, newValue) => !listEquals(lastValue, newValue),
    );
  }
}
