// Port of legacy-rn/src/components/driver-select-field.tsx: the many-to-many
// driver picker for a vehicle, backed by the `drivers` table (not the
// `data_lists` driver entries).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/drivers/drivers.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

class DriverSelectField extends ConsumerStatefulWidget {
  const DriverSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.placeholder,
  });

  final String label;
  final List<int> value;
  final ValueChanged<List<int>> onChanged;
  final String? placeholder;

  @override
  ConsumerState<DriverSelectField> createState() => _DriverSelectFieldState();
}

class _DriverSelectFieldState extends ConsumerState<DriverSelectField> {
  var _drivers = <Driver>[];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// Legacy reloads on mount and whenever the modal opens or closes.
  Future<List<Driver>> _reload() async {
    final list = await DriverRepository(ref.read(databaseProvider)).all();
    if (mounted) setState(() => _drivers = list);
    return list;
  }

  void _toggle(List<int> value, int id) => widget.onChanged(
    value.contains(id) ? value.where((v) => v != id).toList() : [...value, id],
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final value = widget.value;
    final selected = _drivers.where((d) => value.contains(d.id)).toList();
    final summary = selected.isEmpty
        ? (widget.placeholder ?? l.maintenanceDriversAssignPlaceholder)
        : selected.length == 1
        ? selected.first.name
        : l.maintenanceDriversAssignedCount(selected.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1.5),
      children: [
        Text(widget.label, style: tw(TwSize.sm, TwWeight.medium, p.foreground)),
        Pressed(
          opacity: 0.8,
          semanticLabel: widget.label,
          onTap: _open,
          child: Container(
            padding: EdgeInsetsDirectional.fromSTEB(
              sp(4),
              sp(2.5),
              sp(2.5),
              sp(2.5),
            ),
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: ExcludeSemantics(
              child: Row(
                spacing: sp(3),
                children: [
                  Icon(Ionicons.people, size: 18, color: p.brand),
                  Expanded(
                    child: Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tw(
                        TwSize.base,
                        TwWeight.regular,
                        selected.isNotEmpty ? p.foreground : p.foregroundMuted,
                      ),
                    ),
                  ),
                  if (selected.length > 1)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: sp(2),
                        vertical: sp(0.5),
                      ),
                      decoration: BoxDecoration(
                        color: p.brand.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        '${selected.length}',
                        style: tw(
                          TwSize.px11,
                          TwWeight.semibold,
                          p.brand,
                          mono: true,
                        ),
                      ),
                    ),
                  Container(
                    width: sp(9),
                    height: sp(9),
                    decoration: BoxDecoration(
                      color: p.brand,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Ionicons.add, size: 22, color: p.onBrand),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (selected.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: sp(0.5)),
            child: Wrap(
              spacing: sp(2),
              runSpacing: sp(2),
              children: [
                for (final driver in selected)
                  Pressed(
                    opacity: 0.8,
                    semanticLabel: l.maintenanceDriversRemoveAssignment(
                      driver.name,
                    ),
                    onTap: () => _toggle(value, driver.id),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: sp(2.5),
                        vertical: sp(1),
                      ),
                      decoration: BoxDecoration(
                        color: p.backgroundElevated,
                        border: Border.all(color: p.border),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: ExcludeSemantics(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: sp(1.5),
                          children: [
                            Text(
                              driver.name,
                              style: tw(
                                TwSize.xs,
                                TwWeight.medium,
                                p.foreground,
                              ),
                            ),
                            Icon(
                              Ionicons.close,
                              size: 12,
                              color: p.foregroundMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _open() async {
    await _reload();
    if (!mounted) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: const Color(0x99000000),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (dialog, _, _) => _DriverDialog(
        drivers: _drivers,
        value: widget.value,
        onChanged: widget.onChanged,
        reload: _reload,
      ),
    );
    await _reload();
  }
}

/// The modal keeps its own copy of the selection, since the parent's
/// `value` only reaches it through a rebuild of the field, not the dialog.
class _DriverDialog extends ConsumerStatefulWidget {
  const _DriverDialog({
    required this.drivers,
    required this.value,
    required this.onChanged,
    required this.reload,
  });

  final List<Driver> drivers;
  final List<int> value;
  final ValueChanged<List<int>> onChanged;
  final Future<List<Driver>> Function() reload;

  @override
  ConsumerState<_DriverDialog> createState() => _DriverDialogState();
}

class _DriverDialogState extends ConsumerState<_DriverDialog> {
  late var _drivers = widget.drivers;
  late var _value = widget.value;
  final _query = TextEditingController();
  final _newName = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    _newName.dispose();
    super.dispose();
  }

  void _set(List<int> next) {
    setState(() => _value = next);
    widget.onChanged(next);
  }

  void _toggle(int id) => _set(
    _value.contains(id)
        ? _value.where((v) => v != id).toList()
        : [..._value, id],
  );

  Future<void> _add() async {
    final name = _newName.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) return;
    final existing = _drivers
        .where((d) => d.name.toLowerCase() == name.toLowerCase())
        .firstOrNull;
    if (existing != null) {
      _toggle(existing.id);
      _newName.clear();
      return;
    }
    final created = await DriverRepository(ref.read(databaseProvider))
        .create(DriverInput(name: name));
    if (created != null) {
      final list = await widget.reload();
      if (!mounted) return;
      setState(() => _drivers = list);
      _set([..._value, created.id]);
    }
    _newName.clear();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final query = _query.text.trim().toLowerCase();
    final visible = query.isEmpty
        ? _drivers
        : _drivers
              .where(
                (d) => '${d.name} ${d.licenseNumber ?? ''}'
                    .toLowerCase()
                    .contains(query),
              )
              .toList();
    final input = tw(TwSize.base, TwWeight.regular, p.foreground);
    final hint = tw(TwSize.base, TwWeight.regular, p.foregroundMuted);
    return SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(6)),
          child: Material(
            type: MaterialType.transparency,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.8,
              ),
              child: Container(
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
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l.maintenanceDriversAssign,
                            style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                          ),
                          Pressed(
                            opacity: 0.7,
                            semanticLabel: l.commonClose,
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: sp(9),
                              height: sp(9),
                              decoration: BoxDecoration(
                                color: p.backgroundElevated,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Ionicons.close,
                                size: 20,
                                color: p.foreground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_drivers.length > 5)
                      Container(
                        margin: EdgeInsets.only(bottom: sp(2)),
                        padding: EdgeInsets.symmetric(
                          horizontal: sp(3),
                          vertical: sp(1),
                        ),
                        decoration: BoxDecoration(
                          color: p.card,
                          border: Border.all(color: p.border),
                          borderRadius: BorderRadius.circular(radius2xl),
                        ),
                        child: Row(
                          spacing: sp(2),
                          children: [
                            Icon(
                              Ionicons.search,
                              size: 18,
                              color: p.foregroundMuted,
                            ),
                            Expanded(
                              child: TextField(
                                controller: _query,
                                onChanged: (_) => setState(() {}),
                                style: input,
                                cursorColor: p.brand,
                                decoration:
                                    InputDecoration.collapsed(
                                      hintText: l.vehiclesDropdownSearchCars,
                                      hintStyle: hint,
                                    ).copyWith(
                                      contentPadding: EdgeInsets.symmetric(
                                        vertical: sp(2),
                                      ),
                                      isDense: true,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Flexible(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: sp(72)),
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            if (visible.isEmpty)
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: sp(6)),
                                child: Text(
                                  l.maintenanceDriversEmptyTitle,
                                  textAlign: TextAlign.center,
                                  style: tw(
                                    TwSize.sm,
                                    TwWeight.regular,
                                    p.foregroundMuted,
                                  ),
                                ),
                              ),
                            for (final driver in visible)
                              _row(p, l, driver, _value.contains(driver.id)),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      margin: EdgeInsets.only(top: sp(2)),
                      child: CustomPaint(
                        painter: _DashedTop(p.border),
                        child: Padding(
                          padding: EdgeInsets.only(top: sp(3)),
                          child: Row(
                            spacing: sp(2),
                            children: [
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: sp(3),
                                    vertical: sp(2.5),
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.card,
                                    border: Border.all(color: p.border),
                                    borderRadius: BorderRadius.circular(
                                      radius2xl,
                                    ),
                                  ),
                                  child: TextField(
                                    controller: _newName,
                                    onSubmitted: (_) => _add(),
                                    style: input,
                                    cursorColor: p.brand,
                                    decoration: InputDecoration.collapsed(
                                      hintText:
                                          l.maintenanceDriversNamePlaceholder,
                                      hintStyle: hint,
                                    ),
                                  ),
                                ),
                              ),
                              Pressed(
                                opacity: 0.9,
                                semanticLabel: l.maintenanceDriversAdd,
                                onTap: _add,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: sp(4),
                                    vertical: sp(2.5),
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.brand,
                                    borderRadius: BorderRadius.circular(
                                      radius2xl,
                                    ),
                                  ),
                                  child: Icon(
                                    Ionicons.add,
                                    size: 20,
                                    color: p.onBrand,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(
    AppPalette p,
    AppLocalizations l,
    Driver driver,
    bool checked,
  ) => Semantics(
    checked: checked,
    child: Pressed(
      opacity: 0.7,
      semanticLabel: driver.name,
      onTap: () => _toggle(driver.id),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(3)),
        child: ExcludeSemantics(
          child: Row(
            spacing: sp(3),
            children: [
              Container(
                width: sp(6),
                height: sp(6),
                decoration: BoxDecoration(
                  color: checked ? p.brand : null,
                  border: Border.all(
                    color: checked ? p.brand : p.border,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(radiusMd),
                ),
                child: checked
                    ? Icon(Ionicons.checkmark, size: 16, color: p.onBrand)
                    : null,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      driver.name,
                      style: tw(TwSize.base, TwWeight.medium, p.foreground),
                    ),
                    Text(
                      driver.licenseNumber ??
                          driver.phone ??
                          l.maintenanceDriversNoContact,
                      style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                    ),
                  ],
                ),
              ),
              if (!driver.isActive)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: sp(2),
                    vertical: sp(0.5),
                  ),
                  decoration: BoxDecoration(
                    color: p.backgroundElevated,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    l.maintenanceDriversInactive,
                    style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Legacy `border-t border-dashed`: a 1px dashed line along the top edge.
class _DashedTop extends CustomPainter {
  const _DashedTop(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + 3, 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedTop old) => old.color != color;
}
