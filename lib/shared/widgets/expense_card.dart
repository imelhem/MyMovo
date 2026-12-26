// Port of legacy-rn/src/components/expense-card.tsx.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
    final title = typeName.isNotEmpty ? typeName : expense.category;
    final when = [
      expense.date,
      if (expense.time case final t? when t.isNotEmpty) t,
    ].join(', ');
    final sub = [when, note ?? l.maintenanceCardNoDescription].join(' · ');
    // App UI design: a row of the list card. What it was for and what it cost;
    // when, and the note, beneath.
    return Pressed(
      opacity: 0.8,
      semanticLabel: '$title, ${f.money(expense.amount)}, $sub',
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Row(
                spacing: sp(3),
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: tw(TwSize.base, TwWeight.medium, p.foreground),
                    ),
                  ),
                  Text(
                    f.money(expense.amount),
                    style: tw(
                      TwSize.lg,
                      TwWeight.medium,
                      p.foreground,
                      mono: true,
                    ),
                  ),
                ],
              ),
              Text(
                sub,
                style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
