import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/theme/app_theme.dart';

/// Outlined toggle with one filled choice.
class ChoicePill<T> extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context), text = Theme.of(context).textTheme;
    return Container(
      decoration: ShapeDecoration(
          shape: StadiumBorder(side: BorderSide(color: c.ink, width: 2))),
      padding: const EdgeInsets.all(2),
      child: Row(children: [
        for (final MapEntry(:key, value: label) in options.entries)
          Expanded(
            child: Semantics(
              button: true,
              inMutuallyExclusiveGroup: true,
              selected: key == value,
              child: InkWell(
                customBorder: const StadiumBorder(),
                focusColor: c.track,
                onTap: () => onChanged(key),
                child: AnimatedContainer(
                  duration:
                      Motion.reduced(context) ? Duration.zero : Motion.quick,
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                      horizontal: Space.s, vertical: Space.xs),
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: key == value ? c.ink : c.ink.withValues(alpha: 0),
                  ),
                  child: Text(label,
                      textAlign: TextAlign.center,
                      style: text.labelLarge!.copyWith(
                          color: key == value ? c.paper : c.ink)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
