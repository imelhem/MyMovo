// Port of legacy-rn/src/app/checklists.tsx: a vehicle's pending and
// completed checklist runs (expandable, tickable, swipe to delete) and the
// template editor.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_version.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../data/checklists/checklists.dart';
import '../../data/users/users.dart' show UserAction;
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/swipeable_row.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';

class ChecklistsScreen extends ConsumerStatefulWidget {
  const ChecklistsScreen({super.key});

  @override
  ConsumerState<ChecklistsScreen> createState() => _ChecklistsState();
}

class _ChecklistsState extends ConsumerState<ChecklistsScreen>
    with FocusTask<ChecklistsScreen> {
  var _vehicles = <Vehicle>[];
  int? _selectedId;
  var _templates = <ChecklistTemplate>[];
  var _templateItems = <int, List<ChecklistTemplateItem>>{};
  int? _expandedTemplate;
  int? _expandedRun;
  final _newTemplate = TextEditingController();
  final _newItem = TextEditingController();
  var _runs = <ChecklistRun>[];
  var _runsRequest = 0;

  /// Legacy shows the spinner only until the first load.
  var _loaded = false;

  ChecklistRepository get _repo =>
      ChecklistRepository(ref.read(databaseProvider));

  @override
  String get focusPath => '/checklists';

  @override
  void dispose() {
    _newTemplate.dispose();
    _newItem.dispose();
    super.dispose();
  }

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final vehiclesRepo = VehicleRepository(db);
    final list = await vehiclesRepo.all();
    final lastId = await ref.read(settingsRepositoryProvider).lastVehicleId();
    final resolved =
        (lastId != null
            ? list.where((v) => v.id == lastId).firstOrNull?.id
            : null) ??
        list.firstOrNull?.id ??
        (await vehiclesRepo.primary())?.id;
    if (!isCurrent()) return;
    setState(() {
      _vehicles = list;
      _selectedId = resolved;
    });
    await _refreshTemplates();
    if (isCurrent()) setState(() => _loaded = true);
    await _loadRuns();
  }

  Future<void> _refreshTemplates() async {
    final list = await _repo.templates();
    final items = <int, List<ChecklistTemplateItem>>{
      for (final t in list) t.id: await _repo.templateItems(t.id),
    };
    if (!mounted) return;
    setState(() {
      _templates = list;
      _templateItems = items;
    });
  }

  Future<void> _loadRuns() async {
    final id = _selectedId;
    if (id == null) return;
    final request = ++_runsRequest;
    final list = await _repo.runs(id);
    if (mounted && request == _runsRequest) setState(() => _runs = list);
  }

  void _selectVehicle(int id, [Vehicle? _]) {
    setState(() => _selectedId = id);
    ref.read(settingsRepositoryProvider).setLastVehicleId(id);
    _loadRuns();
  }

  Future<void> _addTemplate() async {
    final clean = _newTemplate.text.trim();
    if (clean.isEmpty) return;
    await _repo.createTemplate(clean);
    _newTemplate.clear();
    await _refreshTemplates();
  }

  Future<void> _confirmDeleteTemplate(ChecklistTemplate tpl) async {
    final l = AppLocalizations.of(context);
    final ok = await showAlertButtons<bool>(
      context,
      l.commonDialogDeleteChecklistTitle,
      l.commonDialogDeleteChecklistMessage(tpl.name),
      [
        AlertButton(l.commonCancel, false, style: AlertButtonStyle.cancel),
        AlertButton(l.commonDelete, true, style: AlertButtonStyle.destructive),
      ],
    );
    if (ok != true) return;
    await _repo.deleteTemplate(tpl.id);
    await _refreshTemplates();
  }

  Future<void> _addItem(int templateId) async {
    final clean = _newItem.text.trim();
    if (clean.isEmpty) return;
    await _repo.addTemplateItem(templateId, clean);
    _newItem.clear();
    await _refreshTemplates();
  }

  Future<void> _deleteItem(int itemId) async {
    await _repo.deleteTemplateItem(itemId);
    await _refreshTemplates();
  }

  Future<void> _deleteRun(ChecklistRun run) async {
    await _repo.deleteRun(run.id);
    if (mounted) setState(() => _runs.removeWhere((r) => r.id == run.id));
  }

  Future<void> _toggleRunItem(int runId, int itemId, bool checked) async {
    await _repo.setRunItemChecked(itemId, !checked);
    if (!mounted) return;
    setState(() {
      _runs = [
        for (final r in _runs)
          r.id == runId ? r.withItemChecked(itemId, !checked) : r,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final canCreate = ref.watch(
      sessionProvider.select((s) => s.can(UserAction.create)),
    );
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: ScreenHeader(
                title: l.maintenanceChecklistsTitle,
                backTo: '/settings',
                actions: [if (canCreate) _startButton(p, l)],
              ),
            ),
            Expanded(
              child: !_loaded
                  ? Center(child: CircularProgressIndicator(color: p.brand))
                  : _body(p, l),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AppPalette p, AppLocalizations l) {
    final pending = _runs.where((r) => !r.isComplete).toList();
    final completed = _runs.where((r) => r.isComplete).toList();
    final heading = tw(TwSize.xl, TwWeight.bold, p.foreground);
    Widget runRow(ChecklistRun run) => _RunRow(
      key: ValueKey(run.id),
      run: run,
      open: _expandedRun == run.id,
      onToggleOpen: () =>
          setState(() => _expandedRun = _expandedRun == run.id ? null : run.id),
      onToggleItem: (itemId, checked) =>
          _toggleRunItem(run.id, itemId, checked),
      onDelete: () => _deleteRun(run),
    );
    final version = ref.watch(appVersionProvider).value ?? '0.0.0';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        for (final (i, section) in <Widget>[
          Semantics(
            label: l.maintenanceChecklistsVehicle,
            container: true,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: VehicleDropdown(
                vehicles: _vehicles,
                selectedId: _selectedId,
                onSelect: _selectVehicle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(2),
            children: [
              Text(
                l.maintenanceChecklistsPending(pending.length),
                style: heading,
              ),
              if (pending.isEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: sp(8),
                    vertical: sp(10),
                  ),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    spacing: sp(2),
                    children: [
                      Icon(
                        Ionicons.checkboxOutline,
                        size: 36,
                        color: p.foregroundMuted,
                      ),
                      Text(
                        l.maintenanceChecklistsNothingPending,
                        textAlign: TextAlign.center,
                        style: tw(
                          TwSize.sm,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...pending.map(runRow),
            ],
          ),
          if (completed.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: sp(2),
              children: [
                Text(
                  l.maintenanceChecklistsCompleted(completed.length),
                  style: heading,
                ),
                ...completed.map(runRow),
              ],
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(2),
            children: [
              Text(l.maintenanceChecklistsTemplates, style: heading),
              // App UI design: templates as rows of one card, the new
              // template field at its foot.
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final tpl in _templates) ...[
                      _templateCard(p, l, tpl),
                      Container(height: 1, color: p.background),
                    ],
                    Padding(
                      padding: EdgeInsets.all(sp(3)),
                      child: _addRow(
                        p,
                        controller: _newTemplate,
                        placeholder: l.maintenanceChecklistsNewTemplate,
                        label: l.maintenanceChecklistsAddTemplate,
                        onSubmit: _addTemplate,
                        large: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(top: sp(6), bottom: sp(2)),
            child: Column(
              spacing: sp(4),
              children: [
                Container(height: 1, color: p.border),
                Text(
                  '${l.commonAppName} · ${appVersionLabel(version)}',
                  textAlign: TextAlign.center,
                  style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
                ),
              ],
            ),
          ),
        ].indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 16),
            child: section,
          ),
      ],
    );
  }

  Widget _templateCard(
    AppPalette p,
    AppLocalizations l,
    ChecklistTemplate tpl,
  ) {
    final open = _expandedTemplate == tpl.id;
    final items = _templateItems[tpl.id] ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.all(sp(3)),
          child: Row(
            spacing: sp(2),
            children: [
              Expanded(
                child: Pressed(
                  opacity: 0.8,
                  onTap: () {
                    // One shared draft, as legacy: it shows only in the
                    // open template.
                    _newItem.clear();
                    setState(() => _expandedTemplate = open ? null : tpl.id);
                  },
                  child: Row(
                    spacing: sp(3),
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: p.backgroundElevated,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Ionicons.listOutline,
                          size: 20,
                          color: p.brand,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tpl.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tw(
                                TwSize.base,
                                TwWeight.bold,
                                p.foreground,
                              ).copyWith(fontSize: 17),
                            ),
                            Text(
                              l.maintenanceChecklistsItemsCount(tpl.itemCount),
                              style: tw(
                                TwSize.sm,
                                TwWeight.regular,
                                p.foreground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Pressed(
                semanticLabel: l.maintenanceChecklistsDeleteTemplate(tpl.name),
                onTap: () => _confirmDeleteTemplate(tpl),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Ionicons.trashOutline,
                    size: 18,
                    color: p.foregroundMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (open)
          Container(
            padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.background)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: sp(2),
              children: [
                for (final item in items)
                  Row(
                    spacing: sp(2),
                    children: [
                      Expanded(
                        child: Text(
                          item.label,
                          style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                        ),
                      ),
                      Pressed(
                        semanticLabel: l.maintenanceChecklistsRemoveItem(
                          item.label,
                        ),
                        onTap: () => _deleteItem(item.id),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(
                            Ionicons.closeCircleOutline,
                            size: 18,
                            color: p.foregroundMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                Padding(
                  padding: EdgeInsets.only(top: sp(1)),
                  child: _addRow(
                    p,
                    controller: _newItem,
                    placeholder: l.maintenanceChecklistsAddItem,
                    label: l.maintenanceChecklistsAddItem,
                    onSubmit: () => _addItem(tpl.id),
                    large: false,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// A text input with a square brand "add" button beside it.
  Widget _addRow(
    AppPalette p, {
    required TextEditingController controller,
    required String placeholder,
    required String label,
    required VoidCallback onSubmit,
    required bool large,
  }) {
    final radius = BorderRadius.circular(large ? radius2xl : radiusXl);
    final style = tw(
      large ? TwSize.base : TwSize.sm,
      TwWeight.regular,
      p.foreground,
    );
    final border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide.none,
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(2),
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onSubmit(),
              style: style,
              decoration: InputDecoration(
                isDense: true,
                hintText: placeholder,
                hintStyle: style.copyWith(color: p.foregroundMuted),
                filled: true,
                fillColor: p.backgroundElevated,
                contentPadding: large
                    ? EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3))
                    : EdgeInsets.symmetric(
                        horizontal: sp(3),
                        vertical: sp(2.5),
                      ),
                enabledBorder: border,
                focusedBorder: border,
              ),
            ),
          ),
          Pressed(
            opacity: 0.9,
            semanticLabel: label,
            onTap: onSubmit,
            child: Container(
              width: sp(large ? 12 : 11),
              decoration: BoxDecoration(color: p.brand, borderRadius: radius),
              child: Icon(
                Ionicons.add,
                size: large ? 22 : 20,
                color: p.onBrand,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// App UI design: the header Add button (Go to garage without a vehicle).
  Widget _startButton(AppPalette p, AppLocalizations l) {
    final hasVehicle = _selectedId != null;
    return Opacity(
      opacity: _loaded ? 1 : 0.5,
      child: HeaderAddButton(
        label: hasVehicle ? l.commonAdd : null,
        semanticLabel: hasVehicle
            ? l.maintenanceChecklistFormNew
            : l.vehiclesDropdownGoToGarage,
        onTap: () {
          if (!_loaded) return;
          context.openLegacy(
            hasVehicle ? '/checklist-form?vehicleId=$_selectedId' : '/garage',
          );
        },
      ),
    );
  }
}

class _RunRow extends StatelessWidget {
  const _RunRow({
    super.key,
    required this.run,
    required this.open,
    required this.onToggleOpen,
    required this.onToggleItem,
    required this.onDelete,
  });

  final ChecklistRun run;
  final bool open;
  final VoidCallback onToggleOpen;
  final void Function(int itemId, bool checked) onToggleItem;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final done = run.items.where((i) => i.checked).length;
    final complete = run.isComplete;
    final time = run.time != null && run.time!.isNotEmpty
        ? ' · ${run.time}'
        : '';
    return SwipeableRow(
      onDelete: onDelete,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Pressed(
              opacity: 0.8,
              onTap: onToggleOpen,
              child: Padding(
                padding: EdgeInsets.all(sp(4)),
                child: Row(
                  spacing: sp(3),
                  children: [
                    // App UI design: a filled check for a finished run.
                    if (complete)
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: p.brand,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Ionicons.checkmark,
                          size: 20,
                          color: p.onBrand,
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: sp(0.5),
                        children: [
                          Text(
                            run.templateName ?? l.maintenanceTimelineChecklist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tw(
                              TwSize.base,
                              TwWeight.bold,
                              p.foreground,
                            ).copyWith(fontSize: 17),
                          ),
                          Text(
                            '${run.date}$time · ${l.maintenanceChecklistsRunProgress(done, run.items.length)}',
                            style: tw(
                              TwSize.sm,
                              TwWeight.regular,
                              p.foreground,
                            ),
                          ),
                          if (!complete)
                            Padding(
                              padding: EdgeInsets.only(top: sp(2)),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  height: 8,
                                  color: p.backgroundElevated,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: FractionallySizedBox(
                                    widthFactor: run.items.isEmpty
                                        ? 0
                                        : done / run.items.length,
                                    heightFactor: 1,
                                    child: ColoredBox(color: p.brand),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      rtl ? Ionicons.chevronBack : Ionicons.chevronForward,
                      size: 20,
                      color: p.foregroundMuted,
                    ),
                  ],
                ),
              ),
            ),
            if (open)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: sp(4),
                  vertical: sp(3),
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: p.background)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: sp(1),
                  children: [
                    for (final item in run.items)
                      Semantics(
                        checked: item.checked,
                        child: Pressed(
                          opacity: 0.7,
                          semanticLabel: item.label,
                          onTap: () => onToggleItem(item.id, item.checked),
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: sp(1.5)),
                            child: ExcludeSemantics(
                              child: Row(
                                spacing: sp(2),
                                children: [
                                  Icon(
                                    item.checked
                                        ? Ionicons.checkmarkCircle
                                        : Ionicons.ellipseOutline,
                                    size: 20,
                                    color: item.checked
                                        ? p.teal
                                        : p.foregroundMuted,
                                  ),
                                  Expanded(
                                    child: Text(
                                      item.label,
                                      style: tw(
                                        TwSize.sm,
                                        TwWeight.regular,
                                        item.checked
                                            ? p.foregroundMuted
                                            : p.foreground,
                                        decoration: item.checked
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (run.notes != null && run.notes!.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: sp(1)),
                        child: Text(
                          run.notes!,
                          style: tw(
                            TwSize.sm,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
