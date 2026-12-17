// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ts_core/ts_core.dart';
import 'package:ts_state/ts_state.dart';

/// Searchable picker for the user's default time zone.
///
/// The list is filtered rather than paged: with ~50 curated zones a search box
/// is enough, and typing "york", "eastern" or "-05" all reach US Eastern.
class TimeZonePickerDialog extends ConsumerStatefulWidget {
  const TimeZonePickerDialog({super.key});

  @override
  ConsumerState<TimeZonePickerDialog> createState() =>
      _TimeZonePickerDialogState();
}

class _TimeZonePickerDialogState extends ConsumerState<TimeZonePickerDialog> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _filtered(List<String> zones) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return zones;
    return zones.where((zone) {
      // Match the raw IANA name, the friendly form, and the offset, so
      // "new york", "america/new", and "-05:00" all find the same zone.
      final haystack = '$zone ${TimeZones.displayName(zone)} '
              '${TimeZones.offsetLabel(zone)}'
          .toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = ref.watch(defaultTimeZoneProvider);
    final zones = _filtered(ref.watch(timeZoneOptionsProvider));

    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: LayoutConstants.dialogMaxWidth,
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Default Time Zone',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search zones',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: zones.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text('No matching time zones'),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: zones.length,
                      itemBuilder: (context, index) {
                        final zone = zones[index];
                        final selected = zone == current;
                        return ListTile(
                          title: Text(TimeZones.displayName(zone)),
                          subtitle: Text(
                            '$zone · ${TimeZones.offsetLabel(zone)}',
                          ),
                          trailing: selected
                              ? Icon(Icons.check,
                                  color: theme.colorScheme.primary)
                              : null,
                          selected: selected,
                          onTap: () {
                            ref
                                .read(defaultTimeZoneProvider.notifier)
                                .set(zone);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the default time zone picker.
Future<void> showTimeZonePickerDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => const TimeZonePickerDialog(),
  );
}
