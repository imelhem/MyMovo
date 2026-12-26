// Port of legacy-rn/src/app/checklist-run.tsx: one checklist run, every
// item a checkbox saved as it is tapped. Reached from the garage's
// pending checklist card.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/checklists/checklists.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/tw.dart';
import '../../app/router.dart';

class ChecklistRunScreen extends ConsumerStatefulWidget {
  const ChecklistRunScreen({super.key, this.runParam});
  final String? runParam;

  @override
  ConsumerState<ChecklistRunScreen> createState() => _ChecklistRunState();
}

class _ChecklistRunState extends ConsumerState<ChecklistRunScreen> {
  late final int? _runId = widget.runParam == null
      ? null
      : int.tryParse(widget.runParam!);
  ChecklistRun? _run;

  /// No run id means nothing to load.
  late var _loading = _runId != null;

  ChecklistRepository get _repo =>
      ChecklistRepository(ref.read(databaseProvider));

  @override
  void initState() {
    super.initState();
    final id = _runId;
    if (id != null) {
      _repo.runById(id).then((found) {
        if (mounted) {
          setState(() {
            _run = found;
            _loading = false;
          });
        }
      });
    }
  }

  Future<void> _toggle(ChecklistRunItem item) async {
    await _repo.setRunItemChecked(item.id, !item.checked);
    if (!mounted) return;
    setState(() => _run = _run?.withItemChecked(item.id, !item.checked));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final run = _run;
    final muted = tw(TwSize.sm, TwWeight.regular, p.foregroundMuted);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
              child: Row(
                spacing: sp(3),
                children: [
                  Pressed(
                    opacity: 0.7,
                    semanticLabel: l.commonBack,
                    onTap: () => context.canPop()
                        ? context.popOrHome()
                        : context.go('/'),
                    child: Container(
                      width: sp(10),
                      height: sp(10),
                      decoration: BoxDecoration(
                        color: p.backgroundElevated,
                        shape: BoxShape.circle,
                      ),
                      // Legacy keeps `chevron-back` in RTL here.
                      child: Icon(
                        Ionicons.chevronBack,
                        size: 22,
                        color: p.foreground,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            run?.templateName ?? l.maintenanceTimelineChecklist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                          ),
                        ),
                        if (run != null)
                          Text(
                            '${run.date}${run.time != null && run.time!.isNotEmpty ? ' · ${run.time}' : ''}',
                            style: tw(
                              TwSize.xs,
                              TwWeight.regular,
                              p.foregroundMuted,
                              mono: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? Center(child: Text(l.commonLoading, style: muted))
                  : run == null
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(8)),
                        child: Text(
                          l.maintenanceChecklistsNothingPending,
                          textAlign: TextAlign.center,
                          style: muted,
                        ),
                      ),
                    )
                  : _body(p, l, run),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AppPalette p, AppLocalizations l, ChecklistRun run) {
    final done = run.items.where((i) => i.checked).length;
    final total = run.items.length;
    final complete = run.isComplete;
    final fraction = total > 0 ? (done / total).clamp(0.02, 1.0) : 0.0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        Container(
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: complete ? p.teal.withValues(alpha: 0.1) : p.card,
            border: Border.all(
              color: complete ? p.teal.withValues(alpha: 0.4) : p.border,
            ),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Row(
            spacing: sp(3),
            children: [
              Container(
                width: sp(11),
                height: sp(11),
                decoration: BoxDecoration(
                  color: complete
                      ? p.teal.withValues(alpha: 0.2)
                      : p.brand.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  complete ? Ionicons.checkmarkDone : Ionicons.checkbox,
                  size: 20,
                  color: complete ? p.teal : p.brand,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l.maintenanceChecklistsRunProgress(done, total),
                      style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: sp(0.5) + sp(1.5)),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: sp(1.5),
                          color: p.backgroundElevated,
                          alignment: AlignmentDirectional.centerStart,
                          child: FractionallySizedBox(
                            widthFactor: fraction,
                            heightFactor: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: p.teal,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (complete)
                Text(
                  l.maintenanceChecklistsAllDone,
                  style: tw(TwSize.sm, TwWeight.semibold, p.teal),
                ),
            ],
          ),
        ),
        SizedBox(height: 12),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(1),
            children: [
              for (final (i, item) in run.items.indexed)
                Semantics(
                  checked: item.checked,
                  child: Pressed(
                    opacity: 0.7,
                    semanticLabel: item.label,
                    onTap: () => _toggle(item),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: sp(4),
                        vertical: sp(3.5),
                      ),
                      decoration: BoxDecoration(
                        border: i > 0
                            ? Border(top: BorderSide(color: p.border))
                            : null,
                      ),
                      child: ExcludeSemantics(
                        child: Row(
                          spacing: sp(3),
                          children: [
                            Icon(
                              item.checked
                                  ? Ionicons.checkmarkCircle
                                  : Ionicons.ellipseOutline,
                              size: 22,
                              color: item.checked ? p.teal : p.foregroundMuted,
                            ),
                            Expanded(
                              child: Text(
                                item.label,
                                style: tw(
                                  TwSize.base,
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
            ],
          ),
        ),
        if (run.notes != null && run.notes!.isNotEmpty) ...[
          SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(1)),
            child: Text(
              run.notes!,
              style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
            ),
          ),
        ],
        if (run.attachments != null && run.attachments!.isNotEmpty) ...[
          SizedBox(height: 12),
          AttachmentField(
            value: parseAttachments(run.attachments),
            readOnly: true,
          ),
        ],
      ],
    );
  }
}
