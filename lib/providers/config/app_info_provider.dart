// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Provider that fetches app package info (version, build number, etc.)
final packageInfoProvider = FutureProvider<PackageInfo>((ref) async {
  return PackageInfo.fromPlatform();
});

/// Convenience provider for the app version string.
///
/// Prefers a compile-time APP_VERSION (passed via --dart-define) so the
/// version is available instantly and works reliably on all platforms,
/// including web where [PackageInfo] depends on a version.json fetch that
/// can fail depending on deployment configuration.
final appVersionProvider = Provider<AsyncValue<String>>((ref) {
  const envVersion = String.fromEnvironment('APP_VERSION');
  if (envVersion.isNotEmpty) {
    return const AsyncValue.data(envVersion);
  }
  return ref.watch(packageInfoProvider).whenData((info) => info.version);
});
