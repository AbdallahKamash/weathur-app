import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/main_screen.dart';
import 'package:weathur_app/vars.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SaveButton extends StatefulWidget {
  const SaveButton({super.key, required this.load});

  final bool load;

  @override
  State<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<SaveButton> {
  bool isPressed = false;
  bool isTapped = false;

  @override
  Widget build(BuildContext context) {
    final s = MediaQuery.sizeOf(context);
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
    return AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      constraints: const BoxConstraints(maxWidth: 250),
      width: isPressed ? s.width - 5 : s.width,
      height: isPressed ? 55 : 60,
      margin: EdgeInsets.all(isPressed ? 15 : 20),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          color: isPressed ? secondColor! : secondColor!.withValues(alpha: 0),
          border: Border.fromBorderSide(BorderSide(color: secondColor!, width: 2))),
      child: InkWell(
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          onHighlightChanged: (s) {
            setState(() {
              isPressed = s;
            });
          },
          onTap: () {
            if (!isTapped) {
              setState(() {
                isTapped = true;
              });

              savePrefs();

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const MainScreen()),
              );

              setState(() {
                isTapped = false;
              });
            }
          },
          child: isTapped
              ? SpinKitThreeBounce(
                  color: isPressed ? mainColor! : secondColor!,
                  size: 30,
                )
              : Center(
                  child: AnimatedDefaultTextStyle(
                      style: TextStyle(
                          fontFamily: 'ClashDisplay', fontSize: 20, color: isPressed ? mainColor! : secondColor!, fontWeight: FontWeight.bold),
                      duration: const Duration(milliseconds: 100),
                      child: const Text('Save')),
                )),
    );
  }
}

void savePrefs() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  prefs.setInt('unit', unitType);
  prefs.setInt('temp', tempType);
  prefs.setInt('length', lengthType);

  unitType = (prefs.getInt('unit')) ?? 1;
  tempType = (prefs.getInt('temp')) ?? 1;
  lengthType = (prefs.getInt('length')) ?? 1;
}
