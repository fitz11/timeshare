// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ts_domain/ts_domain.dart';

/// Renders an event marker for a given [EventShape] and [Color].
class EventMarker extends StatelessWidget {
  final EventShape shape;
  final Color color;
  final double size;

  const EventMarker({
    super.key,
    required this.shape,
    required this.color,
    this.size = 8,
  });

  @override
  Widget build(BuildContext context) {
    return switch (shape) {
      EventShape.circle => _box(BoxShape.circle),
      EventShape.square => _box(BoxShape.rectangle),
      EventShape.diamond => _diamond(),
      EventShape.triangle => _triangle(),
    };
  }

  Widget _box(BoxShape boxShape) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: boxShape),
    );
  }

  Widget _diamond() {
    return Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: size * 0.75,
        height: size * 0.75,
        decoration: BoxDecoration(color: color),
      ),
    );
  }

  Widget _triangle() {
    return ClipPath(
      clipper: _TriangleClipper(),
      child: Container(
        width: size,
        height: size,
        color: color,
      ),
    );
  }
}

class _TriangleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
