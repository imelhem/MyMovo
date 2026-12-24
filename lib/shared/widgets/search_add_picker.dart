// Port of legacy-rn/src/components/search-add-picker.tsx: one input is both
// the list filter and the new item's name.
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

typedef PickerOption = ({String id, String name});

/// Legacy `normalizePickerName`: trimmed, inner whitespace collapsed.
String normalizePickerName(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Legacy `pickerNameKey` (`toLocaleLowerCase`).
String pickerNameKey(String name) => normalizePickerName(name).toLowerCase();

/// What the open picker shows; the parent updates it as its list reloads
/// or its selection changes (the legacy component re-rendered on props).
class SearchAddPickerState extends ChangeNotifier {
  SearchAddPickerState({
    List<PickerOption> items = const [],
    Set<String> selectedIds = const {},
    bool loading = false,
  }) {
    _items = items;
    _selectedIds = selectedIds;
    _loading = loading;
  }

  late List<PickerOption> _items;
  late Set<String> _selectedIds;
  late bool _loading;

  List<PickerOption> get items => _items;
  Set<String> get selectedIds => _selectedIds;
  bool get loading => _loading;

  void update({
    List<PickerOption>? items,
    Set<String>? selectedIds,
    bool? loading,
  }) {
    _items = items ?? _items;
    _selectedIds = selectedIds ?? _selectedIds;
    _loading = loading ?? _loading;
    notifyListeners();
  }
}

/// Opens the picker; it closes itself after a single-mode choice.
Future<void> showSearchAddPicker(
  BuildContext context, {
  required String title,
  required SearchAddPickerState state,
  bool multiple = false,
  required ValueChanged<PickerOption> onChoose,
  required ValueChanged<PickerOption> onConfirm,
  required Future<PickerOption?> Function(String name) onCreate,
  VoidCallback? onClear,
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: AppLocalizations.of(context).commonClose,
  barrierColor: const Color(0x99000000),
  transitionDuration: const Duration(milliseconds: 200),
  transitionBuilder: (_, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
  pageBuilder: (_, _, _) => SearchAddPicker(
    title: title,
    state: state,
    multiple: multiple,
    onChoose: onChoose,
    onConfirm: onConfirm,
    onCreate: onCreate,
    onClear: onClear,
  ),
);

class SearchAddPicker extends StatefulWidget {
  const SearchAddPicker({
    super.key,
    required this.title,
    required this.state,
    required this.multiple,
    required this.onChoose,
    required this.onConfirm,
    required this.onCreate,
    this.onClear,
  });

  final String title;
  final SearchAddPickerState state;
  final bool multiple;
  final ValueChanged<PickerOption> onChoose;

  /// Enter and plus select an existing match without toggling it off.
  final ValueChanged<PickerOption> onConfirm;
  final Future<PickerOption?> Function(String name) onCreate;
  final VoidCallback? onClear;

  @override
  State<SearchAddPicker> createState() => _SearchAddPickerState();
}

class _SearchAddPickerState extends State<SearchAddPicker> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  // One merged listenable: a new one per build would re-subscribe each time.
  late final Listenable _changes = Listenable.merge([widget.state, _query]);
  var _busy = false;
  var _failed = false;
  var _submitting = false;

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop();

  Future<void> _submit() async {
    final clean = normalizePickerName(_query.text);
    if (clean.isEmpty || widget.state.loading || _submitting) return;
    _submitting = true;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final key = pickerNameKey(_query.text);
      final exact = widget.state.items
          .where((i) => pickerNameKey(i.name) == key)
          .firstOrNull;
      final chosen = exact ?? await widget.onCreate(clean);
      if (!mounted) return;
      if (chosen == null) {
        setState(() => _failed = true);
        return;
      }
      widget.onConfirm(chosen);
      if (widget.multiple) {
        _query.clear();
        _focus.requestFocus();
      } else {
        _close();
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _submitting = false;
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(5), vertical: sp(8)),
            child: Material(
              type: MaterialType.transparency,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 560,
                  maxHeight: media.size.height * 0.85,
                ),
                child: Semantics(
                  scopesRoute: true,
                  explicitChildNodes: true,
                  child: Container(
                    padding: EdgeInsets.all(sp(4)),
                    decoration: BoxDecoration(
                      color: p.card,
                      border: Border.all(color: p.border),
                      borderRadius: BorderRadius.circular(radius2xl),
                    ),
                    child: ListenableBuilder(
                      listenable: _changes,
                      builder: (context, _) => _body(context, p, l),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppPalette p, AppLocalizations l) {
    final state = widget.state;
    final clean = normalizePickerName(_query.text);
    final key = pickerNameKey(_query.text);
    final exact = state.items
        .where((i) => pickerNameKey(i.name) == key)
        .firstOrNull;
    final filtered = state.items
        .where((i) => pickerNameKey(i.name).contains(key))
        .toList();
    final addDisabled = clean.isEmpty || _busy || state.loading;
    final selectedItems = state.items
        .where((i) => state.selectedIds.contains(i.id))
        .toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: sp(4)),
          child: Row(
            spacing: sp(3),
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    widget.title,
                    style: tw(TwSize.xl, TwWeight.semibold, p.foreground),
                  ),
                ),
              ),
              Pressed(
                semanticLabel: l.commonClose,
                onTap: _close,
                child: Container(
                  width: sp(11),
                  height: sp(11),
                  decoration: BoxDecoration(
                    color: p.backgroundElevated,
                    borderRadius: BorderRadius.circular(radiusXl),
                  ),
                  child: Icon(
                    Ionicons.close,
                    size: 21,
                    color: p.foregroundMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: sp(3)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radiusXl),
          ),
          child: Row(
            spacing: sp(2),
            children: [
              Icon(Ionicons.searchOutline, size: 19, color: p.foregroundMuted),
              Expanded(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: sp(12)),
                  child: Center(
                    child: Semantics(
                      label: l.commonListSelectSearchOrAddFor(widget.title),
                      textField: true,
                      child: TextField(
                        controller: _query,
                        focusNode: _focus,
                        autofocus: true,
                        enabled: !_busy,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) {
                          if (_failed) setState(() => _failed = false);
                        },
                        // blurOnSubmit={false}: keep the keyboard open.
                        onSubmitted: (_) {
                          _focus.requestFocus();
                          _submit();
                        },
                        style: tw(TwSize.base, TwWeight.regular, p.foreground),
                        cursorColor: p.brand,
                        decoration: InputDecoration.collapsed(
                          hintText: l.commonListSelectSearchOrAdd,
                          hintStyle: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Semantics(
                enabled: !addDisabled,
                child: Pressed(
                  semanticLabel: exact != null
                      ? l.commonListSelectUseExisting(exact.name)
                      : l.commonListSelectAddNewFor(widget.title),
                  onTap: addDisabled ? null : _submit,
                  child: Opacity(
                    opacity: addDisabled ? 0.4 : 1,
                    child: Container(
                      width: sp(10),
                      height: sp(10),
                      decoration: BoxDecoration(
                        color: p.brand,
                        borderRadius: BorderRadius.circular(radiusLg),
                      ),
                      child: Icon(
                        exact != null ? Ionicons.checkmark : Ionicons.add,
                        size: 23,
                        color: p.onBrand,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.multiple && selectedItems.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: sp(3)),
            child: Wrap(
              spacing: sp(2),
              runSpacing: sp(2),
              children: [
                for (final item in selectedItems)
                  Pressed(
                    semanticLabel: '${l.commonRemove}: ${item.name}',
                    onTap: _busy ? null : () => widget.onChoose(item),
                    child: Container(
                      constraints: BoxConstraints(minHeight: sp(11)),
                      padding: EdgeInsets.symmetric(
                        horizontal: sp(3),
                        vertical: sp(2),
                      ),
                      decoration: BoxDecoration(
                        color: p.card,
                        border: Border.all(color: p.brand),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: sp(2),
                        children: [
                          Text(
                            item.name,
                            style: tw(TwSize.sm, TwWeight.medium, p.brand),
                          ),
                          Icon(Ionicons.close, size: 18, color: p.brand),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(sp(1), sp(2), sp(1), sp(3)),
          child: Text(
            _busy || state.loading
                ? l.commonLoading
                : exact != null
                ? l.commonListSelectExistingHint
                : l.commonListSelectSearchOrAddHint,
            style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
          ),
        ),
        if (_failed)
          Padding(
            padding: EdgeInsets.only(bottom: sp(3)),
            child: Semantics(
              liveRegion: true,
              child: Text(
                l.commonListSelectSaveFailed,
                style: tw(TwSize.sm, TwWeight.regular, p.danger),
              ),
            ),
          ),
        // A ScrollView, as legacy: every row is built, not only visible ones.
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.onClear != null && state.selectedIds.isNotEmpty)
                  _Row(
                    onTap: _busy ? null : widget.onClear,
                    leading: Icon(
                      Ionicons.closeCircleOutline,
                      size: 21,
                      color: p.foregroundMuted,
                    ),
                    label: l.commonListSelectClearSelection,
                    labelStyle: tw(
                      TwSize.sm,
                      TwWeight.regular,
                      p.foregroundMuted,
                    ),
                  ),
                if (!state.loading && filtered.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sp(3),
                      vertical: sp(5),
                    ),
                    child: Text(
                      l.commonListSelectNoMatches,
                      style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                    ),
                  ),
                for (final (i, item) in filtered.indexed) ...[
                  // contentContainerStyle gap: 4 (pixels).
                  if (i > 0 ||
                      (widget.onClear != null && state.selectedIds.isNotEmpty))
                    const SizedBox(height: 4),
                  _option(p, item, state.selectedIds.contains(item.id)),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: sp(4)),
          child: Pressed(
            onTap: _close,
            child: Container(
              constraints: BoxConstraints(minHeight: sp(12)),
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              decoration: BoxDecoration(
                color: p.backgroundElevated,
                borderRadius: BorderRadius.circular(radiusXl),
              ),
              child: Text(
                widget.multiple && state.selectedIds.isNotEmpty
                    ? '${l.commonDone} (${state.selectedIds.length})'
                    : l.commonDone,
                style: tw(TwSize.base, TwWeight.semibold, p.foreground),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _option(AppPalette p, PickerOption item, bool selected) => Semantics(
    checked: selected,
    selected: widget.multiple ? null : selected,
    inMutuallyExclusiveGroup: !widget.multiple,
    enabled: !_busy,
    child: _Row(
      selected: selected,
      onTap: _busy
          ? null
          : () {
              widget.onChoose(item);
              if (!widget.multiple) _close();
            },
      leading: Container(
        width: sp(6),
        height: sp(6),
        decoration: BoxDecoration(
          color: selected ? p.brand : null,
          border: Border.all(color: selected ? p.brand : p.border),
          borderRadius: BorderRadius.circular(
            widget.multiple ? 0.375 * twRem : 999,
          ),
        ),
        child: selected
            ? Icon(Ionicons.checkmark, size: 15, color: p.onBrand)
            : null,
      ),
      label: item.name,
      labelStyle: tw(TwSize.base, TwWeight.regular, p.foreground),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.onTap,
    required this.leading,
    required this.label,
    required this.labelStyle,
    this.selected = false,
  });

  final VoidCallback? onTap;
  final Widget leading;
  final String label;
  final TextStyle labelStyle;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressed(
      opacity: 1,
      button: false,
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: sp(12)),
        padding: EdgeInsets.all(sp(3)),
        decoration: BoxDecoration(
          color: selected ? p.brand.withValues(alpha: 0.1) : null,
          borderRadius: BorderRadius.circular(radiusXl),
        ),
        child: ExcludeSemantics(
          child: Row(
            spacing: sp(3),
            children: [
              leading,
              Expanded(child: Text(label, style: labelStyle)),
            ],
          ),
        ),
      ),
    );
  }
}
