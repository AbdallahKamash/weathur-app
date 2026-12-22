import 'package:animated_toggle_switch/animated_toggle_switch.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/vars.dart';

class UnitToggle extends StatefulWidget {
  const UnitToggle({super.key});

  @override
  State<UnitToggle> createState() => _UnitToggleState();
}

class _UnitToggleState extends State<UnitToggle> with TickerProviderStateMixin {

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
        current: unitType,
        values: const [0, 1],
        iconOpacity: 0.2,
        iconAnimationCurve: Curves.easeInOutCubicEmphasized,
        iconBuilder: (i) => Center(
            child: AnimatedDefaultTextStyle(
                style: TextStyle(fontFamily: 'ClashDisplay', color: unitType == i ? secondColor! : secondColor!, fontWeight: FontWeight.w600),
                duration: const Duration(milliseconds: 100),
                child: Text(i == 1 ? 'km' : 'mile'))),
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
        onChanged: (i) {
          setState(() {
            unitType = i;
          });
        });
  }
}
