import 'package:animated_toggle_switch/animated_toggle_switch.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/vars.dart';

class TempToggle extends StatefulWidget {
  const TempToggle({super.key});

  @override
  State<TempToggle> createState() => _TempToggleState();
}

class _TempToggleState extends State<TempToggle> with TickerProviderStateMixin {

  @override
  Widget build(BuildContext context) {
    final isDark = MediaQuery.platformBrightnessOf(context);
    if ((isDark == Brightness.dark && themeMode == 2) || themeMode == 0) {
      setState(() {
        mainColor = hCC2;
        secondColor = hCC1;
      });
    } else {
      setState(() {
        secondColor = hCC2;
        mainColor = hCC1;
      });
    }
    return AnimatedToggleSwitch<int>.size(
        textDirection: TextDirection.rtl,
        current: tempType,
        values: const [0, 1],
        iconOpacity: 0.2,
        iconAnimationCurve: Curves.easeInOutCubicEmphasized,
        iconBuilder: (i) => Center(
            child: AnimatedDefaultTextStyle(
                style: TextStyle(fontFamily: 'ClashDisplay', color: tempType == i ? secondColor! : secondColor!, fontWeight: FontWeight.w600),
                duration: const Duration(milliseconds: 100),
                child: Text(i == 1 ? 'C°' : 'F°'))),
        indicatorSize: const Size.fromWidth(100),
        borderWidth: 2.0,
        iconAnimationType: AnimationType.onHover,
        style: ToggleStyle(
          backgroundColor: Colors.transparent,
          borderColor: secondColor,
          indicatorBorder: Border.fromBorderSide(BorderSide(color: secondColor!, width: 1.5)),
          borderRadius: BorderRadius.circular(25.0),
        ),
        styleBuilder: (i) => ToggleStyle(indicatorColor: mainColor!),
        onChanged: (i) async {
          setState(() {
            tempType = i;
          });
        });
  }
}
