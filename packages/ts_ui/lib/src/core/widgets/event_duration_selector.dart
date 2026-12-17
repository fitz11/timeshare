// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:ts_core/ts_core.dart';

/// Duration picker for the event form: a dropdown of presets plus a "Custom…"
/// entry that opens an hours/minutes dialog.
///
/// A dropdown rather than free text because durations are overwhelmingly one of
/// a handful of values; the custom path exists so the presets are not a ceiling.
class EventDurationSelector extends StatelessWidget {
  final Duration selectedDuration;
  final ValueChanged<Duration> onDurationSelected;

  const EventDurationSelector({
    super.key,
    required this.selectedDuration,
    required this.onDurationSelected,
  });

  /// Presets, with the current value folded in when it is not one of them, so
  /// an event with an unusual duration still shows its real value selected
  /// rather than snapping to the nearest preset.
  List<Duration> get _options {
    const presets = DurationConstants.presets;
    if (presets.contains(selectedDuration)) return presets;
    return [...presets, selectedDuration]..sort();
  }

  @override
  Widget build(BuildContext context) {
    return DropdownMenu<Duration?>(
      initialSelection: selectedDuration,
      expandedInsets: EdgeInsets.zero,
      leadingIcon: const Icon(Icons.hourglass_bottom),
      label: const Text('Duration'),
      requestFocusOnTap: false,
      dropdownMenuEntries: [
        for (final option in _options)
          DropdownMenuEntry(value: option, label: formatDuration(option)),
        // A null value marks the custom entry; the dropdown reverts to the
        // real duration once the dialog resolves.
        const DropdownMenuEntry(value: null, label: 'Custom…'),
      ],
      onSelected: (value) async {
        if (value != null) {
          onDurationSelected(value);
          return;
        }
        final custom = await showCustomDurationDialog(
          context,
          initial: selectedDuration,
        );
        if (custom != null) onDurationSelected(custom);
      },
    );
  }
}

/// Dialog for entering a duration the presets do not cover.
class _CustomDurationDialog extends StatefulWidget {
  final Duration initial;
  const _CustomDurationDialog({required this.initial});

  @override
  State<_CustomDurationDialog> createState() => _CustomDurationDialogState();
}

class _CustomDurationDialogState extends State<_CustomDurationDialog> {
  late int _hours;
  late int _minutes;

  @override
  void initState() {
    super.initState();
    final normalized = normalizeEventDuration(
      widget.initial,
      max: DurationConstants.maxTimedDuration,
    );
    _hours = normalized.inHours;
    _minutes = normalized.inMinutes % 60;
  }

  Duration get _duration => Duration(hours: _hours, minutes: _minutes);

  bool get _isValid =>
      _duration >= DurationConstants.minEventDuration &&
      _duration <= DurationConstants.maxTimedDuration;

  static const _minuteSteps = DurationConstants.customStepMinutes;

  @override
  Widget build(BuildContext context) {
    final maxHours = DurationConstants.maxTimedDuration.inHours;

    return AlertDialog(
      title: const Text('Custom Duration'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _hours,
                  decoration: const InputDecoration(
                    labelText: 'Hours',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (var h = 0; h <= maxHours; h++)
                      DropdownMenuItem(value: h, child: Text('$h')),
                  ],
                  onChanged: (value) =>
                      setState(() => _hours = value ?? _hours),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _minutes - (_minutes % _minuteSteps),
                  decoration: const InputDecoration(
                    labelText: 'Minutes',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (var m = 0; m < 60; m += _minuteSteps)
                      DropdownMenuItem(value: m, child: Text('$m')),
                  ],
                  onChanged: (value) =>
                      setState(() => _minutes = value ?? _minutes),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _isValid
                ? formatDurationLong(_duration)
                : 'Choose between ${formatDuration(DurationConstants.minEventDuration)} '
                    'and ${formatDuration(DurationConstants.maxTimedDuration)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _isValid ? null : Theme.of(context).colorScheme.error,
                ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed:
              _isValid ? () => Navigator.pop(context, _duration) : null,
          child: const Text('Set'),
        ),
      ],
    );
  }
}

/// Opens the custom-duration dialog, returning null if cancelled.
Future<Duration?> showCustomDurationDialog(
  BuildContext context, {
  required Duration initial,
}) {
  return showDialog<Duration>(
    context: context,
    builder: (context) => _CustomDurationDialog(initial: initial),
  );
}
