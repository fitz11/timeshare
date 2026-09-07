// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_data/ts_data.dart';
import 'package:ts_state/ts_state.dart';

void main() {
  setUpAll(TimeZones.initialize);

  late InMemoryUserPreferences preferences;
  late ProviderContainer container;

  ProviderContainer build({String? stored}) {
    preferences = InMemoryUserPreferences(defaultTimeZone: stored);
    return ProviderContainer(
      overrides: [userPreferencesProvider.overrideWithValue(preferences)],
    );
  }

  tearDown(() => container.dispose());

  test('defaults to US Eastern before anything is stored', () {
    container = build();

    expect(container.read(defaultTimeZoneProvider), 'America/New_York');
    expect(
      container.read(defaultTimeZoneProvider),
      TimeZoneConstants.defaultZone,
    );
  });

  test('adopts the stored zone once it loads', () async {
    container = build(stored: 'Europe/Berlin');

    // The provider starts at the default and swaps in the stored value.
    await container.read(defaultTimeZoneProvider.notifier).load();

    expect(container.read(defaultTimeZoneProvider), 'Europe/Berlin');
  });

  test('set persists the choice', () async {
    container = build();

    await container.read(defaultTimeZoneProvider.notifier).set('Asia/Tokyo');

    expect(container.read(defaultTimeZoneProvider), 'Asia/Tokyo');
    expect(await preferences.readDefaultTimeZone(), 'Asia/Tokyo');
  });

  test('rejects a zone the database does not know', () async {
    container = build();

    await container
        .read(defaultTimeZoneProvider.notifier)
        .set('Mars/Olympus_Mons');

    expect(container.read(defaultTimeZoneProvider), TimeZoneConstants.defaultZone);
    expect(await preferences.readDefaultTimeZone(), isNull);
  });

  test('reset restores the default and clears storage', () async {
    container = build();
    await container.read(defaultTimeZoneProvider.notifier).set('Asia/Tokyo');

    await container.read(defaultTimeZoneProvider.notifier).reset();

    expect(container.read(defaultTimeZoneProvider), TimeZoneConstants.defaultZone);
    expect(await preferences.readDefaultTimeZone(), isNull);
  });

  test('a choice made during startup is not reverted by the pending load',
      () async {
    container = build(stored: 'Europe/Berlin');
    final notifier = container.read(defaultTimeZoneProvider.notifier);

    // Change the zone before the startup read has landed.
    await notifier.set('Asia/Tokyo');
    await notifier.load();

    expect(container.read(defaultTimeZoneProvider), 'Asia/Tokyo');
  });

  group('timeZoneOptionsProvider', () {
    test('is the common list when the current zone is in it', () {
      container = build();

      expect(
        container.read(timeZoneOptionsProvider),
        TimeZoneConstants.commonZones,
      );
    });

    test('prepends a chosen zone that is not in the common list', () async {
      container = build();
      await container
          .read(defaultTimeZoneProvider.notifier)
          .set('Africa/Accra');

      final options = container.read(timeZoneOptionsProvider);

      expect(options.first, 'Africa/Accra');
      expect(options.length, TimeZoneConstants.commonZones.length + 1);
    });
  });
}
