// Port of legacy-rn/src/components/list-select-field.tsx: a field that picks
// one item of a user list, and can add to it.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/lists/lists.dart';
import '../../l10n/gen/app_localizations.dart';
import 'form_fields.dart';
import 'search_add_picker.dart';
import 'tw.dart';

class ListSelectField extends ConsumerStatefulWidget {
  const ListSelectField({
    super.key,
    required this.label,
    required this.category,
    required this.valueId,
    required this.onChanged,
    this.onAdd,
    this.placeholder,
    this.error,
  });

  final String label;
  final ListCategory category;
  final int? valueId;

  /// The item comes along so a parent's name field never reads a stale list.
  final void Function(int? id, ListItem? item) onChanged;
  final ValueChanged<ListItem>? onAdd;
  final String? placeholder;
  final String? error;

  @override
  ConsumerState<ListSelectField> createState() => _ListSelectFieldState();
}

class _ListSelectFieldState extends ConsumerState<ListSelectField> {
  List<ListItem> _items = const [];
  ListItem? _created;
  final _picker = SearchAddPickerState(loading: true);
  var _generation = 0;

  ListRepository get _lists => ListRepository(ref.read(databaseProvider));

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ListSelectField old) {
    super.didUpdateWidget(old);
    if (old.category != widget.category) _load();
    if (old.valueId != widget.valueId) {
      // Not during build: the open picker listens to this state.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncPicker();
      });
    }
  }

  @override
  void dispose() {
    _picker.dispose();
    super.dispose();
  }

  void _syncPicker() => _picker.update(
    items: [for (final i in _items) (id: '${i.id}', name: i.name)],
    selectedIds: widget.valueId == null ? {} : {'${widget.valueId}'},
  );

  /// Legacy reloads on mount and whenever the picker opens or closes.
  Future<void> _load() async {
    final request = ++_generation;
    final list = await _lists.items(widget.category);
    if (!mounted || request != _generation) return;
    setState(() => _items = list);
    _syncPicker();
    _picker.update(loading: false);
  }

  void _select(PickerOption option) {
    final item =
        _items.where((i) => '${i.id}' == option.id).firstOrNull ??
        ('${_created?.id}' == option.id ? _created : null);
    if (item != null) widget.onChanged(item.id, item);
  }

  Future<PickerOption?> _create(String name) async {
    // Recheck the database: the list may have changed since the picker opened.
    final current = await _lists.items(widget.category);
    final existing = current
        .where((i) => pickerNameKey(i.name) == pickerNameKey(name))
        .firstOrNull;
    final item = existing ?? await _lists.add(widget.category, name);
    if (item == null) return null;
    _created = item;
    final list = await _lists.items(widget.category);
    if (mounted) {
      setState(() => _items = list);
      _syncPicker();
    }
    if (existing == null) widget.onAdd?.call(item);
    return (id: '${item.id}', name: item.name);
  }

  Future<void> _open() async {
    _picker.update(loading: true);
    _syncPicker();
    final opened = _load();
    await showSearchAddPicker(
      context,
      title: widget.label,
      state: _picker,
      onChoose: _select,
      onConfirm: _select,
      onCreate: _create,
      onClear: () {
        widget.onChanged(null, null);
        Navigator.of(context).pop();
      },
    );
    await opened;
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final selectedName = _items
        .where((i) => i.id == widget.valueId)
        .firstOrNull
        ?.name;
    final error = widget.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1.5),
      children: [
        Pressed(
          opacity: 1,
          semanticLabel: widget.label,
          onTap: _open,
          child: Container(
            constraints: BoxConstraints(minHeight: sp(12)),
            padding: EdgeInsetsDirectional.fromSTEB(
              sp(4),
              sp(2.5),
              sp(2.5),
              sp(2.5),
            ),
            decoration: FieldGroup.contains(context)
                ? null
                : inputSurface(p, error: error != null && error.isNotEmpty),
            child: ExcludeSemantics(
              child: Row(
                spacing: sp(3),
                children: [
                  // App UI design: the label inside the card, over the value.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          widget.label,
                          style: tw(
                            TwSize.sm,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                        Text(
                          selectedName ??
                              widget.placeholder ??
                              l.commonListSelectSelect,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            selectedName != null
                                ? p.foreground
                                : p.foregroundMuted,
                          ).copyWith(fontSize: 17, height: 24 / 17),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: sp(9),
                    height: sp(9),
                    decoration: BoxDecoration(
                      color: p.brand,
                      borderRadius: BorderRadius.circular(radiusLg),
                    ),
                    child: Icon(
                      Ionicons.searchOutline,
                      size: 19,
                      color: p.onBrand,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (error != null && error.isNotEmpty)
          Text(error, style: tw(TwSize.xs, TwWeight.regular, p.danger)),
      ],
    );
  }
}
