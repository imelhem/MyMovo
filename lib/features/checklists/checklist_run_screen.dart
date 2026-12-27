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
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(14),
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
                            style: tw(
                              TwSize.x2l,
                              TwWeight.bold,
                              p.foreground,
                            ).copyWith(fontSize: 26),
                          ),
                        ),
                        if (run != null)
                          Text(
                            '${run.date}${run.time != null && run.time!.isNotEmpty ? ' · ${run.time}' : ''}',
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
    final fraction = total > 0 ? done / total : 0.0;
    final remainingBar = p.onBrand.withValues(alpha: 0.25);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        // App UI design: progress on the brand fill, one segment per item
        // (a plain bar for long lists).
        Container(
          padding: EdgeInsets.all(sp(5)),
          decoration: BoxDecoration(
            color: p.brand,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(4),
            children: [
              Row(
                spacing: sp(3),
                children: [
                  Expanded(
                    child: Text(
                      l.maintenanceChecklistsRunProgress(done, total),
                      style: tw(
                        TwSize.x2l,
                        TwWeight.bold,
                        p.onBrand,
                      ).copyWith(fontSize: 30),
                    ),
                  ),
                  Text(
                    complete
                        ? l.maintenanceChecklistsAllDone
                        : l.maintenanceChecklistsToGo(total - done),
                    style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
                  ),
                ],
              ),
              ExcludeSemantics(
                child: total > 0 && total <= 12
                    ? Row(
                        spacing: 6,
                        children: [
                          for (var n = 0; n < total; n++)
                            Expanded(
                              child: Container(
                                height: 10,
                                decoration: BoxDecoration(
                                  color: n < done
                                      ? const Color(0xFFFFFFFF)
                                      : remainingBar,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                        ],
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: 10,
                          color: remainingBar,
                          alignment: AlignmentDirectional.centerStart,
                          child: FractionallySizedBox(
                            widthFactor: fraction,
                            heightFactor: 1,
                            child: const ColoredBox(color: Color(0xFFFFFFFF)),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        SizedBox(height: sp(4)),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, item) in run.items.indexed) ...[
                if (i > 0) Container(height: 1, color: p.background),
                Semantics(
                  checked: item.checked,
                  child: Pressed(
                    opacity: 0.7,
                    semanticLabel: item.label,
                    onTap: () => _toggle(item),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: sp(5),
                        vertical: sp(4),
                      ),
                      child: ExcludeSemantics(
                        child: Row(
                          spacing: sp(4),
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: item.checked ? p.brand : null,
                                border: item.checked
                                    ? null
                                    : Border.all(
                                        color: p.foregroundMuted,
                                        width: 2,
                                      ),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: item.checked
                                  ? Icon(
                                      Ionicons.checkmark,
                                      size: 18,
                                      color: p.onBrand,
                                    )
                                  : null,
                            ),
                            Expanded(
                              child: Text(
                                item.label,
                                style: tw(
                                  TwSize.base,
                                  TwWeight.regular,
                                  p.foreground,
                                ).copyWith(fontSize: 17),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (run.notes != null && run.notes!.isNotEmpty) ...[
          SizedBox(height: sp(4)),
          Container(
            padding: EdgeInsets.all(sp(5)),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: sp(1),
              children: [
                Text(
                  l.maintenanceChecklistFormNotes,
                  style: tw(TwSize.sm, TwWeight.medium, p.foregroundMuted),
                ),
                Text(
                  run.notes!,
                  style: tw(TwSize.base, TwWeight.regular, p.foreground),
                ),
              ],
            ),
          ),
        ],
        if (run.attachments != null && run.attachments!.isNotEmpty) ...[
          SizedBox(height: sp(4)),
          AttachmentField(
            value: parseAttachments(run.attachments),
            readOnly: true,
          ),
        ],
        SizedBox(height: sp(8)),
        Text(
          l.maintenanceChecklistsSavedAsYouTick,
          textAlign: TextAlign.center,
          style: tw(TwSize.sm, TwWeight.regular, p.foreground),
        ),
      ],
    );
  }
}
