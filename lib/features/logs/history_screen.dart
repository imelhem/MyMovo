// Port of legacy-rn/src/app/history.tsx: one vehicle's full record timeline,
// with search.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/mdi_icons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../data/activity/activity.dart';
import '../../data/activity/dashboard.dart';
import '../../data/activity/record_search.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/empty_screen.dart';
import '../../shared/widgets/record_timeline.dart';
import '../../shared/widgets/search_panel.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<HistoryScreen>
    with FocusTask<HistoryScreen> {
  var _vehicles = <Vehicle>[];
  int? _selectedId;
  var _items = <TimelineItem>[];
  var _loaded = false;
  var _searchOpen = false;
  var _query = '';
  String _typeFilter = 'all';
  var _range = RangeKey.all;
  var _customStart = oneYearAgoIso();
  var _customEnd = todayIso();

  @override
  String get focusPath => '/history';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final settings = ref.read(settingsRepositoryProvider);
    final list = await VehicleRepository(db).all();
    final lastId = await settings.lastVehicleId();
    if (!isCurrent()) return;
    final selected = lastId != null && list.any((v) => v.id == lastId)
        ? lastId
        : list.firstOrNull?.id;
    setState(() {
      _vehicles = list;
      _selectedId = selected;
      _loaded = true;
    });
    if (selected != null) settings.setLastVehicleId(selected);
    await _reload(isCurrent);
  }

  Future<void> _reload([bool Function()? isCurrent]) async {
    final id = _selectedId;
    if (id == null) return;
    final items = await ActivityRepository(ref.read(databaseProvider)).load(id);
    if (mounted && (isCurrent?.call() ?? _selectedId == id)) {
      setState(() => _items = items);
    }
  }

  void _select(int id, [Vehicle? _]) {
    setState(() => _selectedId = id);
    ref.read(settingsRepositoryProvider).setLastVehicleId(id);
    _reload();
  }

  void _toggleSearch() => setState(() {
    if (_searchOpen) {
      _query = '';
      _typeFilter = 'all';
      _range = RangeKey.all;
      _customStart = oneYearAgoIso();
      _customEnd = todayIso();
    }
    _searchOpen = !_searchOpen;
  });

  Future<void> _requestDelete(TimelineItem item) async {
    final l = AppLocalizations.of(context);
    final ok = await showAlertButtons<bool>(
      context,
      l.commonDialogDeleteRecordTitle,
      l.commonDialogDeleteRecordMessage(recordTypeLabel(l, item.kind)),
      [
        AlertButton(l.commonCancel, false, style: AlertButtonStyle.cancel),
        AlertButton(l.commonDelete, true, style: AlertButtonStyle.destructive),
      ],
    );
    if (ok != true) return;
    await ActivityRepository(ref.read(databaseProvider)).delete(item);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    if (_loaded && _vehicles.isEmpty) {
      return Scaffold(
        backgroundColor: p.background,
        body: SafeArea(
          child: EmptyScreen(
            title: l.maintenanceHistory,
            description: l.maintenanceAddVehicleHint,
          ),
        ),
      );
    }
    final bounds = rangeBounds(_range, _customStart.trim(), _customEnd.trim());
    final typeFiltered = _items
        .where(
          (item) =>
              (_typeFilter == 'all' || item.kind.name == _typeFilter) &&
              (bounds == null ||
                  (item.date.compareTo(bounds.from) >= 0 &&
                      item.date.compareTo(bounds.to) <= 0)),
        )
        .toList();
    final labels = recordSearchLabels(l, f);
    final visible = typeFiltered
        .where(
          (item) =>
              _query.trim().isEmpty ||
              matchesTimelineItem(item, _query, labels),
        )
        .toList();
    final filtering =
        _query.trim().isNotEmpty ||
        _typeFilter != 'all' ||
        _range != RangeKey.all;
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(6)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l.maintenanceHistory,
                      style: tw(TwSize.x2l, TwWeight.bold, p.foreground),
                    ),
                  ),
                  Row(
                    spacing: sp(2),
                    children: [
                      _roundButton(
                        p,
                        _searchOpen ? Ionicons.close : Ionicons.search,
                        _searchOpen ? p.brand : p.foreground,
                        _searchOpen
                            ? l.commonSearchCloseSearch
                            : l.commonSearchSearchRecords,
                        _toggleSearch,
                      ),
                      _roundButton(
                        p,
                        Ionicons.close,
                        p.foreground,
                        l.commonClose,
                        () => context.pop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(16)),
                children: [
                  VehicleDropdown(
                    vehicles: _vehicles,
                    selectedId: _selectedId,
                    onSelect: _select,
                  ),
                  if (_searchOpen)
                    SearchPanel(
                      query: _query,
                      onQuery: (q) => setState(() => _query = q),
                      typeOptions: [
                        (
                          key: 'all',
                          label: l.maintenanceReportsFilterAll(_items.length),
                        ),
                        for (final kind in ActivityKind.values)
                          (
                            key: kind.name,
                            label:
                                '${recordTypeLabel(l, kind)} (${_items.where((i) => i.kind == kind).length})',
                          ),
                      ],
                      typeFilter: _typeFilter,
                      onTypeFilter: (key) => setState(() => _typeFilter = key),
                      range: _range,
                      onRange: (r) => setState(() => _range = r),
                      customStart: _customStart,
                      onCustomStart: (v) => setState(() => _customStart = v),
                      customEnd: _customEnd,
                      onCustomEnd: (v) => setState(() => _customEnd = v),
                      totalText: l.maintenanceReportsShowing(
                        visible.length,
                        typeFiltered.length,
                      ),
                    ),
                  if (visible.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: sp(2)),
                      child: RecordTimeline(
                        items: visible,
                        recapItems: _items,
                        showMonthlyRecaps: !filtering,
                        unit: _vehicles
                            .where((v) => v.id == _selectedId)
                            .firstOrNull
                            ?.odometerUnit
                            .name,
                        onEdit: (item) => context.openLegacy(item.editLocation),
                        onDelete: _requestDelete,
                        onView: (item) => context.openLegacy(item.viewLocation),
                      ),
                    )
                  else if (_loaded)
                    _empty(p, l),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roundButton(
    AppPalette p,
    IconData icon,
    Color color,
    String label,
    VoidCallback onTap,
  ) => Pressed(
    opacity: 0.7,
    semanticLabel: label,
    onTap: onTap,
    child: Container(
      width: sp(10),
      height: sp(10),
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 22, color: color),
    ),
  );

  Widget _empty(AppPalette p, AppLocalizations l) => Padding(
    padding: EdgeInsets.symmetric(horizontal: sp(8), vertical: sp(14)),
    child: Column(
      spacing: sp(2),
      children: [
        if (_searchOpen)
          Padding(
            padding: EdgeInsets.only(bottom: sp(3)),
            child: Column(
              spacing: sp(2),
              children: [
                Container(
                  padding: EdgeInsets.all(sp(4)),
                  decoration: BoxDecoration(
                    color: p.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(radius2xl),
                  ),
                  child: Icon(MdiIcons.boomGate, size: 72, color: p.amber),
                ),
                Container(
                  width: sp(16),
                  height: sp(8),
                  decoration: BoxDecoration(
                    color: p.backgroundElevated,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(radiusXl),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: sp(1),
                        height: sp(3),
                        color: p.foregroundMuted.withValues(alpha: 0.4),
                      ),
                      SizedBox(height: sp(2)),
                      Container(
                        width: sp(1),
                        height: sp(3),
                        color: p.foregroundMuted.withValues(alpha: 0.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          Icon(Ionicons.receiptOutline, size: 40, color: p.foregroundMuted),
        Text(
          _searchOpen
              ? l.commonSearchNoMatches
              : l.maintenanceEmptyHistoryTitle,
          style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
        ),
        Text(
          _searchOpen
              ? l.maintenanceReportsTryDifferentSearch
              : l.maintenanceEmptyHistoryHint,
          textAlign: TextAlign.center,
          style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
        ),
      ],
    ),
  );
}
