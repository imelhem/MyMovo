// Port of legacy-rn/src/app/history.tsx: one vehicle's full record timeline,
// with search.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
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
import '../../shared/day_label.dart';
import '../../shared/log_form/form_chrome.dart' show ChoicePill;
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
    final typeOptions = <SearchTypeOption>[
      (key: 'all', label: l.maintenanceReportsFilterAll(_items.length)),
      for (final kind in ActivityKind.values)
        (
          key: kind.name,
          label:
              '${recordTypeLabel(l, kind)} (${_items.where((i) => i.kind == kind).length})',
        ),
    ];
    final lang = ref.watch(languageProvider).languageCode;
    final unit = _vehicles
        .where((v) => v.id == _selectedId)
        .firstOrNull
        ?.odometerUnit
        .name;
    final groups = <({String date, int offset, List<TimelineItem> items})>[];
    for (final (i, item) in visible.indexed) {
      if (groups.isNotEmpty && groups.last.date == item.date) {
        groups.last.items.add(item);
      } else {
        groups.add((date: item.date, offset: i, items: [item]));
      }
    }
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
            // App UI design: back square, title, search square.
            Padding(
              padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(4)),
              child: Row(
                spacing: sp(3),
                children: [
                  _squareButton(
                    p,
                    Directionality.of(context) == TextDirection.rtl
                        ? Ionicons.chevronForward
                        : Ionicons.chevronBack,
                    p.foreground,
                    l.commonClose,
                    () => context.popOrHome(),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.maintenanceHistory,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(
                          TwSize.x2l,
                          TwWeight.bold,
                          p.foreground,
                        ).copyWith(fontSize: 28),
                      ),
                    ),
                  ),
                  _squareButton(
                    p,
                    _searchOpen ? Ionicons.close : Ionicons.search,
                    _searchOpen ? p.brand : p.foreground,
                    _searchOpen
                        ? l.commonSearchCloseSearch
                        : l.commonSearchSearchRecords,
                    _toggleSearch,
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
                  if (!_searchOpen)
                    // App UI design: the type filter always to hand.
                    Padding(
                      padding: EdgeInsets.only(top: sp(3)),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: sp(2),
                          children: [
                            for (final o in typeOptions)
                              ChoicePill(
                                label: o.label,
                                active: _typeFilter == o.key,
                                onTap: () =>
                                    setState(() => _typeFilter = o.key),
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (_searchOpen)
                    SearchPanel(
                      query: _query,
                      onQuery: (q) => setState(() => _query = q),
                      typeOptions: typeOptions,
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
                  // App UI design: the records grouped under day headings.
                  for (final (index, group) in groups.indexed) ...[
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        top: sp(index == 0 ? 4 : 2),
                        bottom: sp(2),
                        start: sp(1),
                      ),
                      child: Text(
                        dayHeading(l, group.date, lang),
                        style: tw(
                          TwSize.sm,
                          TwWeight.semibold,
                          p.foregroundMuted,
                        ),
                      ),
                    ),
                    RecordTimeline(
                      items: group.items,
                      recapItems: _items,
                      showMonthlyRecaps:
                          !filtering &&
                          (index == 0 ||
                              groups[index - 1].date.substring(0, 7) !=
                                  group.date.substring(0, 7)),
                      unit: unit,
                      onEdit: (item) => context.openLegacy(item.editLocation),
                      onDelete: _requestDelete,
                      onView: (item) => context.openLegacy(item.viewLocation),
                      adPlacement: (
                        offset: group.offset,
                        total: visible.length,
                      ),
                    ),
                  ],
                  if (visible.isEmpty && _loaded) _empty(p, l),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _squareButton(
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
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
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
          const SearchNoMatchesArt()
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
