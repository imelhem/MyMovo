// The Overview's budget card and its dialog (App UI design; legacy had no
// budget). The amount is a preference, not a table, so the legacy schema
// stays as it is.
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart' show jsNumberString;
import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/js_number.dart';
import '../../../domain/reports/budget.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../shared/widgets/tw.dart';

/// The monthly budget, or null when none is set.
class BudgetController extends Notifier<double?> {
  static const key = 'reports.monthly_budget';

  @override
  double? build() {
    final v = ref.watch(preferencesProvider).getDouble(key);
    return v == null || v <= 0 ? null : v;
  }

  Future<void> set(double? amount) async {
    final prefs = ref.read(preferencesProvider);
    if (amount == null || amount <= 0) {
      await prefs.remove(key);
      state = null;
    } else {
      await prefs.setDouble(key, amount);
      state = amount;
    }
  }
}

final budgetProvider = NotifierProvider<BudgetController, double?>(
  BudgetController.new,
);

/// Asks for the monthly budget. Empty or zero removes it.
Future<void> editBudget(BuildContext context, WidgetRef ref) async {
  final current = ref.read(budgetProvider);
  final result = await showDialog<({double? amount})>(
    context: context,
    builder: (_) => _BudgetDialog(current: current),
  );
  if (result != null) {
    await ref.read(budgetProvider.notifier).set(result.amount);
  }
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.current});

  final double? current;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final _field = TextEditingController(
    text: widget.current == null ? '' : jsNumberString(widget.current!),
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() {
    final v = jsNumber(_field.text.trim().replaceAll(',', '.'));
    Navigator.of(context).pop((amount: v.isFinite && v > 0 ? v : null));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    return AlertDialog(
      title: Text(l.reportsBudgetMonthly),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            TextField(
              key: const Key('budget-field'),
              controller: _field,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              onSubmitted: (_) => _save(),
            ),
            Text(
              l.reportsBudgetHint,
              style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.current != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop((amount: null)),
            style: TextButton.styleFrom(foregroundColor: p.danger),
            child: Text(l.commonRemove),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.commonCancel),
        ),
        TextButton(onPressed: _save, child: Text(l.commonSave)),
      ],
    );
  }
}

/// "$22.27 left of your $200 budget.", the spent bar with the budget
/// marked at its end, and the figures beneath. Tap to change the budget.
class BudgetCard extends ConsumerWidget {
  const BudgetCard({super.key, required this.spent, required this.months});

  /// The period's total cost.
  final num spent;

  /// Calendar months the period spans ([budgetMonths]).
  final int months;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final monthly = ref.watch(budgetProvider);
    final title = Text(
      l.reportsBudgetTitle,
      style: tw(TwSize.base, TwWeight.semibold, p.foreground),
    );
    final sentence = tw(
      TwSize.lg,
      TwWeight.bold,
      p.foreground,
    ).copyWith(fontSize: 20, height: 1.3);

    final Widget body;
    if (monthly == null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(3),
        children: [
          title,
          Text(
            l.reportsBudgetEmpty,
            style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: 10),
              decoration: BoxDecoration(
                color: p.brand,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                l.reportsBudgetSet,
                style: tw(TwSize.sm, TwWeight.semibold, p.onBrand),
              ),
            ),
          ),
        ],
      );
    } else {
      final budget = monthly * months;
      final use = budgetUse(budget: budget, spent: spent);
      final over = use.left < 0;
      final figure = tw(
        TwSize.sm,
        TwWeight.regular,
        p.foreground,
        mono: true,
      ).copyWith(fontSize: 15);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(3),
        children: [
          title,
          Text(
            over
                ? l.reportsBudgetOver(f.money(-use.left), f.money(budget))
                : l.reportsBudgetLeft(f.money(use.left), f.money(budget)),
            style: sentence,
          ),
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 20,
                    color: p.backgroundElevated,
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: use.used.clamp(0.0, 1.0),
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: over ? p.danger : p.amberFill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // The budget line.
              Container(width: 3, height: 28, color: p.foreground),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  l.reportsBudgetSpent(f.money(spent)),
                  style: figure,
                ),
              ),
              Text(f.money(budget), style: figure),
            ],
          ),
          if (months > 1)
            Text(
              l.reportsBudgetPerMonth(f.money(monthly), months),
              style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
            ),
        ],
      );
    }

    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => editBudget(context, ref),
        child: Container(
          key: const Key('budget-card'),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
          ),
          child: body,
        ),
      ),
    );
  }
}
