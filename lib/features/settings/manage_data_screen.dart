// Port of legacy-rn/src/app/manage-data.tsx: one row per editable list with
// its saved count, each opening the list editor.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/lists/lists.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/focus_task.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/app_footer.dart';
import '../../shared/widgets/brand_text.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/tw.dart';
import 'list_icons.dart';

class ManageDataScreen extends ConsumerStatefulWidget {
  const ManageDataScreen({super.key});

  @override
  ConsumerState<ManageDataScreen> createState() => _ManageDataState();
}

class _ManageDataState extends ConsumerState<ManageDataScreen>
    with FocusTask<ManageDataScreen> {
  var _counts = <ListCategory, int>{};

  @override
  String get focusPath => '/manage-data';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final repo = ListRepository(ref.read(databaseProvider));
    final next = <ListCategory, int>{};
    for (final c in ListCategory.values) {
      next[c] = (await repo.items(c)).length;
    }
    if (isCurrent()) setState(() => _counts = next);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final muted = tw(TwSize.sm, TwWeight.regular, p.foregroundMuted);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: ScreenHeader(
                title: l.maintenanceManageDataTitle,
                backTo: '/settings',
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(16)),
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: sp(2)),
                    child: BrandText(
                      l.maintenanceManageDataSubtitle,
                      style: tw(TwSize.base, TwWeight.regular, p.foreground),
                    ),
                  ),
                  SizedBox(height: sp(3)),
                  // App UI design: one borderless card, hairline rows, the
                  // count at the end.
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (n, c) in ListCategory.values.indexed) ...[
                          if (n > 0) Container(height: 1, color: p.border),
                          Semantics(
                            button: true,
                            hint: c == ListCategory.fuelType
                                ? null
                                : l.maintenanceManageDataSavedCount(
                                    _counts[c] ?? 0,
                                  ),
                            child: Pressed(
                              opacity: 0.7,
                              onTap: () => unawaited(
                                context.push(
                                  Uri(
                                    path: '/list-editor',
                                    queryParameters: {'category': c.key},
                                  ).toString(),
                                ),
                              ),
                              child: Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  sp(4),
                                  sp(3),
                                  sp(3),
                                  sp(3),
                                ),
                                child: Row(
                                  spacing: sp(3),
                                  children: [
                                    Container(
                                      width: sp(10),
                                      height: sp(10),
                                      decoration: BoxDecoration(
                                        color: p.backgroundElevated,
                                        borderRadius: BorderRadius.circular(
                                          radiusXl,
                                        ),
                                      ),
                                      child: Icon(
                                        listCategoryIcon(c),
                                        size: 20,
                                        color: p.brand,
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          BrandText(
                                            listCategoryRowLabel(l, c),
                                            style: tw(
                                              TwSize.base,
                                              TwWeight.medium,
                                              p.foreground,
                                            ).copyWith(fontSize: 17),
                                          ),
                                          if (c == ListCategory.fuelType)
                                            BrandText(
                                              l.maintenanceManageDataFixedFuelTypes,
                                              style: muted,
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (c != ListCategory.fuelType)
                                      ExcludeSemantics(
                                        child: Text(
                                          '${_counts[c] ?? 0}',
                                          style: tw(
                                            TwSize.base,
                                            TwWeight.medium,
                                            p.foreground,
                                          ),
                                        ),
                                      ),
                                    Icon(
                                      rtl
                                          ? Ionicons.chevronBack
                                          : Ionicons.chevronForward,
                                      size: 18,
                                      color: p.foregroundMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const AppFooter(),
          ],
        ),
      ),
    );
  }
}
