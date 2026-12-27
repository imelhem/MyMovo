// Port of legacy-rn/src/app/list-editor.tsx: add, rename and delete the
// entries of one list, with how often each is used. Fuel types are fixed
// and read-only; an expense category opens its expense report instead.
//
// Deep link: /list-editor?category=gas_station&title=… (an unknown
// category falls back to fuel types, as legacy's default).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/lists/lists.dart';
import '../../data/vehicles/vehicles.dart' show vehicleFuelTypes;
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/inline_modal.dart';
import '../../shared/widgets/swipeable_row.dart';
import '../../shared/widgets/tw.dart';
import 'list_icons.dart';
import '../../app/router.dart';

class ListEditorScreen extends ConsumerStatefulWidget {
  const ListEditorScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<ListEditorScreen> createState() => _ListEditorState();
}

class _ListEditorState extends ConsumerState<ListEditorScreen>
    with FocusTask<ListEditorScreen> {
  var _items = <ListItem>[];
  var _usage = <String, int>{};
  var _first = true;
  var _editOpen = false;
  int? _editingId;
  final _name = TextEditingController();

  ListCategory get _category =>
      ListCategory.fromKey(widget.params['category'] ?? '') ??
      ListCategory.fuelType;

  bool get _fixed => _category == ListCategory.fuelType;

  String _title(AppLocalizations l) =>
      widget.params['title'] ??
      listCategoryLabel(l, _category) ??
      l.maintenanceListEditorList;

  ListRepository get _repo => ListRepository(ref.read(databaseProvider));

  @override
  String get focusPath => '/list-editor';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Future<void> load(bool Function() isCurrent) async {
    final c = _category;
    final list = await _repo.items(c);
    final counts = await _repo.usageCounts(c);
    if (!isCurrent()) return;
    setState(() {
      _items = c == ListCategory.fuelType
          ? [
              for (final (i, name) in vehicleFuelTypes.indexed)
                ListItem(id: -(i + 1), category: c, name: name, createdAt: ''),
            ]
          : list;
      _usage = counts;
      _first = false;
    });
  }

  Future<void> _reload() async {
    final c = _category;
    final list = await _repo.items(c);
    final counts = await _repo.usageCounts(c);
    if (!mounted) return;
    setState(() {
      _items = list;
      _usage = counts;
    });
  }

  void _openEditor(ListItem? item) {
    if (_fixed) return;
    setState(() {
      _editingId = item?.id;
      _name.text = item?.name ?? '';
      _editOpen = true;
    });
  }

  Future<void> _save() async {
    if (_fixed) return;
    final clean = _name.text.trim();
    if (clean.isEmpty) return;
    final id = _editingId;
    if (id != null) {
      await _repo.rename(id, clean, _category);
    } else {
      await _repo.add(_category, clean);
    }
    if (!mounted) return;
    setState(() => _editOpen = false);
    await _reload();
  }

  Future<void> _requestDelete(ListItem item) async {
    if (_fixed) return;
    final l = AppLocalizations.of(context);
    final ok = await showAlertButtons(
      context,
      l.commonDialogDeleteEntryTitle,
      l.commonDialogDeleteEntryMessage(item.name, _title(l).toLowerCase()),
      [
        AlertButton(l.commonCancel, false, style: AlertButtonStyle.cancel),
        AlertButton(l.commonDelete, true, style: AlertButtonStyle.destructive),
      ],
    );
    if (ok != true) return;
    await _repo.delete(item.id, _category);
    await _reload();
  }

  void _openRow(ListItem item) {
    if (_fixed) return;
    if (_category == ListCategory.expenseCategory) {
      // Legacy's old `/expense-report?category=…` now lives in Reports.
      unawaited(
        context.push(
          Uri(
            path: '/reports',
            queryParameters: {'tab': 'expense', 'category': item.name},
          ).toString(),
        ),
      );
      return;
    }
    _openEditor(item);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final title = _title(l);
    final muted = tw(TwSize.sm, TwWeight.regular, p.foregroundMuted);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: tw(TwSize.x2l, TwWeight.bold, p.foreground),
                          ),
                        ),
                      ),
                      if (!_fixed)
                        HeaderAddButton(onTap: () => _openEditor(null)),
                      Pressed(
                        opacity: 0.7,
                        semanticLabel: l.commonClose,
                        onTap: () => context.popOrHome(),
                        child: Container(
                          width: sp(10),
                          height: sp(10),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.backgroundElevated,
                          ),
                          child: Icon(
                            Ionicons.close,
                            size: 22,
                            color: p.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_fixed)
                  Padding(
                    padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(3)),
                    child: Text(
                      l.maintenanceManageDataFixedFuelTypes,
                      style: muted,
                    ),
                  ),
                Expanded(
                  child: _first
                      ? Center(child: CircularProgressIndicator(color: p.brand))
                      : failed
                      ? Center(child: Text(l.commonLoading, style: muted))
                      : _list(p, l),
                ),
              ],
            ),
            InlineModal(
              visible: _editOpen,
              onRequestClose: () => setState(() => _editOpen = false),
              child: _editor(p, l),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(AppPalette p, AppLocalizations l) {
    final icon = listCategoryIcon(_category);
    if (_items.isEmpty) {
      return ListView(
        padding: EdgeInsets.symmetric(horizontal: sp(8), vertical: sp(24)),
        children: [
          Column(
            spacing: sp(2),
            children: [
              Icon(icon, size: 40, color: p.foregroundMuted),
              Text(
                l.maintenanceListEditorEmptyTitle,
                style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
              ),
              Text(
                l.maintenanceListEditorEmptyHint,
                textAlign: TextAlign.center,
                style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
              ),
            ],
          ),
        ],
      );
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final expense = _category == ListCategory.expenseCategory;
    final caption = tw(TwSize.sm, TwWeight.regular, p.foreground);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      itemCount: _items.length,
      // App UI design: the rows read as one card, joined by hairlines.
      separatorBuilder: (_, _) => ColoredBox(
        color: p.card,
        child: Container(height: 1, color: p.border),
      ),
      itemBuilder: (context, i) {
        final item = _items[i];
        final count = _usage[item.name] ?? 0;
        return SwipeableRow(
          key: ValueKey(item.id),
          disabled: _fixed,
          onDelete: () => unawaited(_requestDelete(item)),
          child: Semantics(
            button: !_fixed,
            child: Pressed(
              opacity: _fixed ? 1 : 0.8,
              onTap: _fixed ? null : () => _openRow(item),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: sp(4),
                  vertical: sp(3),
                ),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(i == 0 ? 20 : 0),
                    bottom: Radius.circular(i == _items.length - 1 ? 20 : 0),
                  ),
                ),
                child: Row(
                  spacing: sp(3),
                  children: [
                    Container(
                      width: sp(10),
                      height: sp(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: p.backgroundElevated,
                      ),
                      child: Icon(icon, size: 18, color: p.brand),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _fixed ? fuelTypeLabel(l, item.name) : item.name,
                            style: tw(
                              TwSize.base,
                              TwWeight.semibold,
                              p.foreground,
                            ).copyWith(fontSize: 17),
                          ),
                          Text(
                            expense
                                ? l.maintenanceListEditorTapToReport
                                : count > 0
                                ? l.maintenanceListEditorUsedCount(count)
                                : l.maintenanceListEditorNotUsed,
                            style: caption,
                          ),
                        ],
                      ),
                    ),
                    if (!_fixed)
                      Icon(
                        rtl ? Ionicons.chevronBack : Ionicons.chevronForward,
                        size: 18,
                        color: p.foregroundMuted,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _editor(AppPalette p, AppLocalizations l) {
    final editing = _editingId != null;
    final enabled = _name.text.trim().isNotEmpty;
    final style = tw(TwSize.base, TwWeight.regular, p.foreground);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius2xl),
      borderSide: BorderSide(color: p.border),
    );
    Widget button(String label, bool primary, VoidCallback? onTap) => Expanded(
      child: Pressed(
        opacity: 0.8,
        semanticLabel: label,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: sp(3)),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary ? p.brand : p.backgroundElevated,
            border: primary ? null : Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radiusXl),
          ),
          child: Text(
            label,
            style: tw(
              TwSize.sm,
              TwWeight.semibold,
              primary ? p.onBrand : p.foreground,
            ),
          ),
        ),
      ),
    );
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sp(6)),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: sp(3)),
                child: Text(
                  editing
                      ? l.maintenanceListEditorEditEntry
                      : l.maintenanceListEditorAddEntry,
                  style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                ),
              ),
              if (_editOpen)
                TextField(
                  controller: _name,
                  autofocus: true,
                  style: style,
                  cursorColor: p.brand,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: p.backgroundElevated,
                    hintText: l.maintenanceListEditorName,
                    hintStyle: style.copyWith(color: p.foregroundMuted),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: sp(4),
                      vertical: sp(3),
                    ),
                    border: border,
                    enabledBorder: border,
                    focusedBorder: border,
                  ),
                ),
              SizedBox(height: sp(4)),
              Row(
                spacing: sp(2),
                children: [
                  button(
                    l.commonCancel,
                    false,
                    () => setState(() => _editOpen = false),
                  ),
                  button(
                    editing
                        ? l.maintenanceChecklistsSave
                        : l.maintenanceChecklistsAdd,
                    true,
                    enabled ? () => unawaited(_save()) : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
