// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ts_domain/ts_domain.dart';
import 'package:ts_state/ts_state.dart';
import '../core/responsive/responsive.dart';
import '../features/calendar/widgets/cal_drawer.dart';
import '../features/calendar/widgets/fab.dart';
import 'home_appbar.dart';
import 'home_nav_rail.dart';
import 'home_navbar.dart';
import '../features/calendar/calendar_page.dart';
import '../features/friends/friends_page.dart';
import '../features/profile/profile_page.dart';

class HomeScaffold extends ConsumerWidget {
  const HomeScaffold({super.key});

  Widget _buildBody(HomePages currentIndex) {
    switch (currentIndex) {
      case HomePages.profile:
        return ProfilePage();
      case HomePages.calendar:
        return CalendarPage();
      case HomePages.friends:
        return FriendsPage();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final HomePages index = ref.watch(navIndexProvider);

    // Mounts the Google Calendar mirror's auto-sync. It is a no-op unless a
    // Google account is connected and at least one calendar has opted in.
    ref.watch(mirrorAutoSyncProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenSize = getScreenSize(constraints.maxWidth);

        // Mobile layout: bottom navigation bar
        if (screenSize == ScreenSize.mobile) {
          return Scaffold(
            appBar: const HomeAppBar(),
            drawer: index == HomePages.calendar ? const CalDrawer() : null,
            body: _buildBody(index),
            floatingActionButton: const Fab(),
            bottomNavigationBar: const HomeBottomBar(),
          );
        }

        // Tablet/Desktop layout: navigation rail
        return Scaffold(
          appBar: const HomeAppBar(showMenuButton: false),
          body: Row(
            children: [
              HomeNavRail(screenSize: screenSize),
              const VerticalDivider(width: 1, thickness: 1),
              Expanded(child: _buildBody(index)),
            ],
          ),
          floatingActionButton: const Fab(),
        );
      },
    );
  }
}
