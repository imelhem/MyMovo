// Port of legacy-rn/src/components/expense-card.tsx.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/logs/expenses.dart';
import '../../l10n/gen/app_localizations.dart';
import '../labels.dart';
import 'tw.dart';

class ExpenseCard extends ConsumerWidget {
  const ExpenseCard({super.key, required this.expense, required this.onTap});

  final Expense expense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final typeName = formatTypeName(l, expense.categories);
    final note = [
      expense.title,
      expense.description,
    ].whereType<String>().where((s) => s.isNotEmpty).firstOrNull;
    return Pressed(
      opacity: 0.8,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(sp(4)),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Row(
          spacing: sp(3),
          children: [
            Container(
              width: sp(11),
              height: sp(11),
              decoration: BoxDecoration(
                // `bg-amber/15`: the Tailwind amber class is the brand colour.
                color: p.brand.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Ionicons.receipt, size: 20, color: p.brand),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: sp(0.5),
                children: [
                  Text(
                    typeName.isNotEmpty ? typeName : expense.category,
                    style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                  ),
                  Text(
                    note ?? l.maintenanceCardNoDescription,
                    style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                  ),
                  Text(
                    [
                      expense.date,
                      if (expense.time case final t? when t.isNotEmpty) t,
                    ].join(' · '),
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
            Text(
              f.money(expense.amount),
              style: tw(TwSize.lg, TwWeight.semibold, p.foreground, mono: true),
            ),
          ],
        ),
      ),
    );
  }
}
