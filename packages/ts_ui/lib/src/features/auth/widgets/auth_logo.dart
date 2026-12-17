// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

/// Logo widget displayed on the authentication screen.
///
/// Shows the app logo image with a fallback to a calendar icon if the
/// image fails to load.
class AuthLogo extends StatelessWidget {
  const AuthLogo({super.key});

  static const double _size = 100;
  static const double _borderRadius = 20;
  static const double _iconSize = 60;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Container(
        width: _size,
        height: _size,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_borderRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_borderRadius),
          child: Image.asset(
            'assets/timeshareimg.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(_borderRadius),
                ),
                child: Icon(
                  Icons.calendar_month,
                  size: _iconSize,
                  color: theme.colorScheme.primary,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
