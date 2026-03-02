// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:timeshare/constants/constants.dart';
import 'package:timeshare/data/enums.dart';
import 'package:timeshare/ui/core/widgets/event_marker.dart';

/// A reusable shape selector widget for events.
///
/// Displays a row of shape choice chips that allow the user to select
/// an event shape from the available options.
class EventShapeSelector extends StatelessWidget {
  /// The currently selected shape.
  final EventShape selectedShape;

  /// Callback when a shape is selected.
  final ValueChanged<EventShape> onShapeSelected;

  const EventShapeSelector({
    super.key,
    required this.selectedShape,
    required this.onShapeSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Shape',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: EventShapes.options.map((shape) {
            final isSelected = selectedShape == shape;
            return ChoiceChip(
              label: Text(EventShapes.shapeToName(shape)),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  onShapeSelected(shape);
                }
              },
              avatar: SizedBox(
                width: 20,
                height: 20,
                child: Center(
                  child: EventMarker(
                    shape: shape,
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline,
                    size: 14,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
