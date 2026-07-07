// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/material.dart';
import 'package:timeshare/constants/constants.dart';

/// A reusable color selector widget for events.
///
/// Displays a row of color choice chips that allow the user to select
/// an event color from the available options.
class EventColorSelector extends StatelessWidget {
  /// The currently selected color.
  final Color selectedColor;

  /// Callback when a color is selected.
  final ValueChanged<Color> onColorSelected;

  const EventColorSelector({
    super.key,
    required this.selectedColor,
    required this.onColorSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Color',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: EventColors.options.map((color) {
            final isSelected = selectedColor == color;
            return ChoiceChip(
              label: Text(EventColors.colorToName(color)),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  onColorSelected(color);
                }
              },
              avatar: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline,
                    width: isSelected ? 2 : 1,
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
