// App UI design for multi-type records (expense, service): the types as
// chips under a question, then each chosen type's cost and the discount in
// one card.
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/form_fields.dart';
import '../widgets/tw.dart';

/// The chip names in order: list types, extras and the chosen, then any
/// shown before (so an unticked chip stays), with [last] at the end.
/// [shown] is updated in place.
List<String> typeChipNames({
  required List<String> listed,
  required List<String> extras,
  required List<String> selected,
  required Map<String, String> shown,
  String? last,
}) {
  final names = <String, String>{
    for (final n in [...listed, ...extras, ...selected]) n.toLowerCase(): n,
  };
  for (final e in shown.entries) {
    names.putIfAbsent(e.key, () => e.value);
  }
  if (last != null) {
    final key = last.toLowerCase();
    final spelled = names.remove(key) ?? last;
    names[key] = spelled;
  }
  shown
    ..clear()
    ..addAll(names);
  return names.values.toList();
}

/// "What was it for?" (or [title]) over the chips and a "+ New type" chip.
class TypeChipsSection extends StatelessWidget {
  const TypeChipsSection({
    super.key,
    required this.title,
    required this.names,
    required this.isSelected,
    required this.onToggle,
    required this.onMore,
    required this.moreSemanticLabel,
    this.error,
  });

  final String title;
  final List<String> names;
  final bool Function(String name) isSelected;
  final ValueChanged<String> onToggle;
  final VoidCallback onMore;
  final String moreSemanticLabel;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: tw(
              TwSize.lg,
              TwWeight.bold,
              p.foreground,
            ).copyWith(fontSize: 20),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final name in names)
              TypeChip(
                label: name,
                selected: isSelected(name),
                onTap: () => onToggle(name),
              ),
            TypeChip(
              label: l.expenseFormNewType,
              semanticLabel: moreSemanticLabel,
              selected: false,
              onTap: onMore,
            ),
          ],
        ),
        if (error != null)
          Text(error!, style: tw(TwSize.xs, TwWeight.regular, p.danger)),
      ],
    );
  }
}

/// Each chosen type's cost, then [discount], in one card.
class TypeCostsCard extends StatelessWidget {
  const TypeCostsCard({
    super.key,
    required this.selected,
    required this.controllerFor,
    required this.removeLabel,
    required this.onRemove,
    required this.discount,
  });

  final List<String> selected;
  final TextEditingController Function(String name) controllerFor;
  final String Function(String name) removeLabel;
  final ValueChanged<String> onRemove;
  final Widget discount;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FieldGroup(
      rows: [
        for (final name in selected)
          [
            Padding(
              key: ValueKey('cost-${name.toLowerCase()}'),
              padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 10, 10),
              child: Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tw(
                        TwSize.base,
                        TwWeight.regular,
                        p.foreground,
                      ).copyWith(fontSize: 17),
                    ),
                  ),
                  Container(
                    width: 112,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: p.backgroundElevated,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Semantics(
                      label: name,
                      textField: true,
                      child: TextField(
                        controller: controllerFor(name),
                        textAlign: TextAlign.end,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        cursorColor: p.brand,
                        style: tw(
                          TwSize.base,
                          TwWeight.regular,
                          p.foreground,
                          mono: true,
                        ),
                        decoration: InputDecoration.collapsed(
                          hintText: '0.00',
                          hintStyle: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foregroundMuted,
                            mono: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Pressed(
                    opacity: 0.7,
                    semanticLabel: removeLabel(name),
                    onTap: () => onRemove(name),
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(
                        Ionicons.close,
                        size: 20,
                        color: p.foregroundMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        [discount],
      ],
    );
  }
}

/// A type chip; filled when chosen.
class TypeChip extends StatelessWidget {
  const TypeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Pressed(
        opacity: 0.8,
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? p.brand : p.card,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: tw(
                TwSize.base,
                selected ? TwWeight.semibold : TwWeight.medium,
                selected ? p.onBrand : p.foreground,
              ).copyWith(fontSize: 15),
            ),
          ),
        ),
      ),
    );
  }
}
