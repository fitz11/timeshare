// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:timeshare/ui/core/theme/semantic_colors.dart';

/// Avatar widget with online status indicator for the profile page.
///
/// Displays a circular avatar with the user's photo or initials,
/// plus a green online indicator dot.
class ProfileAvatar extends StatelessWidget {
  final String? photoUrl;
  final String initials;
  final double radius;
  final bool showOnlineIndicator;

  const ProfileAvatar({
    super.key,
    this.photoUrl,
    required this.initials,
    this.radius = 48,
    this.showOnlineIndicator = true,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        _AvatarCircle(
          photoUrl: photoUrl,
          initials: initials,
          radius: radius,
          colorScheme: colorScheme,
        ),
        if (showOnlineIndicator)
          Positioned(
            right: 4,
            bottom: 4,
            child: _OnlineIndicator(surfaceColor: colorScheme.surface),
          ),
      ],
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  final String? photoUrl;
  final String initials;
  final double radius;
  final ColorScheme colorScheme;

  const _AvatarCircle({
    required this.photoUrl,
    required this.initials,
    required this.radius,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final displayInitials = initials.isEmpty ? '?' : initials;

    return CircleAvatar(
      radius: radius,
      backgroundColor: colorScheme.primaryContainer,
      foregroundColor: colorScheme.onPrimaryContainer,
      child: photoUrl != null
          ? ClipOval(
              child: Image.network(
                photoUrl!,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _InitialsText(initials: displayInitials),
              ),
            )
          : _InitialsText(initials: displayInitials),
    );
  }
}

class _InitialsText extends StatelessWidget {
  final String initials;

  const _InitialsText({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Text(
      initials,
      style: const TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _OnlineIndicator extends StatelessWidget {
  final Color surfaceColor;

  const _OnlineIndicator({required this.surfaceColor});

  static const double _size = 16;
  static const double _borderWidth = 2;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: context.semanticColors.success,
        shape: BoxShape.circle,
        border: Border.all(
          color: surfaceColor,
          width: _borderWidth,
        ),
      ),
    );
  }
}
