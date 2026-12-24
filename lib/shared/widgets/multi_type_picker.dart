// Port of legacy-rn/src/components/multi-type-modal.tsx: pick several names
// from a user list (service types, expense categories), adding new ones.
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart' show AppDatabase;
import '../../data/lists/lists.dart';
import 'search_add_picker.dart';

/// Opens the multi-select picker. The parent's [selected] list is mirrored
/// here as [onToggle] and [onAdded] change it, so the open picker stays in
/// step without the parent re-rendering it.
Future<void> showMultiTypePicker(
  BuildContext context, {
  required AppDatabase db,
  required String title,
  required ListCategory category,
  required List<String> selected,
  required ValueChanged<String> onToggle,
  required ValueChanged<String> onAdded,
  List<String> extraNames = const [],
}) async {
  final lists = ListRepository(db);
  var items = <ListItem>[];
  var chosen = [...selected];
  final state = SearchAddPickerState(loading: true);

  void sync() {
    // Historical and selected names show even when no longer in the list;
    // the last spelling wins, the first position stays (a JS Map).
    final names = <String, String>{};
    for (final name in [
      for (final i in items) i.name,
      ...extraNames,
      ...chosen,
    ]) {
      names[pickerNameKey(name)] = name;
    }
    state.update(
      items: [for (final e in names.entries) (id: e.key, name: e.value)],
      selectedIds: {for (final name in chosen) pickerNameKey(name)},
    );
  }

  sync();
  lists.items(category).then((list) {
    items = list;
    sync();
    state.update(loading: false);
  });

  bool has(String name) =>
      chosen.any((n) => pickerNameKey(n) == pickerNameKey(name));

  await showSearchAddPicker(
    context,
    title: title,
    state: state,
    multiple: true,
    onChoose: (item) {
      chosen = has(item.name)
          ? [
              for (final n in chosen)
                if (pickerNameKey(n) != pickerNameKey(item.name)) n,
            ]
          : [...chosen, item.name];
      sync();
      onToggle(item.name);
    },
    onConfirm: (item) {
      if (has(item.name)) return;
      chosen = [...chosen, item.name];
      sync();
      onAdded(item.name);
    },
    onCreate: (name) async {
      final current = await lists.items(category);
      final existing = current
          .where((i) => pickerNameKey(i.name) == pickerNameKey(name))
          .firstOrNull;
      final item = existing ?? await lists.add(category, name);
      if (item == null) return null;
      items = await lists.items(category);
      sync();
      return (id: pickerNameKey(item.name), name: item.name);
    },
  );
  // Not disposed: the dialog is still fading out (and rebuilds when the
  // keyboard hides), and an unlistened notifier needs no cleanup.
}
