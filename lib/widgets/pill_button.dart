import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/theme/app_theme.dart';

/// Outlined pill that fills while pressed.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.minWidth = 0,
  });

  final String label;
  final VoidCallback? onPressed;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context);
    bool filled(Set<WidgetState> s) =>
        s.contains(WidgetState.pressed) || s.contains(WidgetState.focused);
    return OutlinedButton(
      onPressed: onPressed,
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(minWidth, 48)),
        padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 10)),
        textStyle:
            WidgetStatePropertyAll(Theme.of(context).textTheme.labelLarge),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        animationDuration:
            Motion.reduced(context) ? Duration.zero : Motion.quick,
        side: WidgetStateProperty.resolveWith((s) => BorderSide(
            width: 2,
            color: s.contains(WidgetState.disabled) ? c.ghost : c.ink)),
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => filled(s) ? c.ink : c.ink.withValues(alpha: 0)),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? c.faint
                : filled(s)
                    ? c.paper
                    : c.ink),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}
