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
                      style: muted,
                    ),
                  ),
                  SizedBox(height: sp(5)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(sp(2), 0, sp(2), sp(2)),
                    child: Semantics(
                      header: true,
                      child: BrandText(
                        l.maintenanceManageDataLists.toUpperCase(),
                        style: tw(
                          TwSize.xs,
                          TwWeight.medium,
                          p.foregroundMuted,
                          wider: true,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: sp(3),
                      vertical: sp(2),
                    ),
                    decoration: BoxDecoration(
                      color: p.card,
                      border: Border.all(color: p.border),
                      borderRadius: BorderRadius.circular(radius3xl),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final c in ListCategory.values)
                          Semantics(
                            button: true,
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
                                padding: EdgeInsets.symmetric(
                                  horizontal: sp(2),
                                  vertical: sp(3),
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
                                            ),
                                          ),
                                          BrandText(
                                            c == ListCategory.fuelType
                                                ? l.maintenanceManageDataFixedFuelTypes
                                                : l.maintenanceManageDataSavedCount(
                                                    _counts[c] ?? 0,
                                                  ),
                                            style: muted,
                                          ),
                                        ],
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
