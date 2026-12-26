// App UI design: a segmented control on the elevated fill; the chosen
// option is a card.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'tw.dart';

class CardSegments<T> extends StatelessWidget {
  const CardSegments({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.semanticLabel,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelect;

  /// Names the group for screen readers when no visible label does.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final row = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        spacing: 4,
        children: [
          for (final (key, label) in options)
            Expanded(
              child: Semantics(
                selected: key == selected,
                child: Pressed(
                  opacity: 1,
                  semanticLabel: label,
                  onTap: () => onSelect(key),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: key == selected ? p.card : null,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: tw(
                          TwSize.base,
                          key == selected ? TwWeight.semibold : TwWeight.medium,
                          p.foreground,
                        ).copyWith(fontSize: 15),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (semanticLabel == null) return row;
    return Semantics(label: semanticLabel, container: true, child: row);
  }
}
