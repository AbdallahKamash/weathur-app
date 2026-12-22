
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:loading_indicator/loading_indicator.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';
import 'vars.dart';

class ChooseCity extends StatefulWidget {
  const ChooseCity({super.key});

  @override
  State<ChooseCity> createState() => _ChooseCityState();
}

class _ChooseCityState extends State<ChooseCity> {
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
      height: isPressed ? 50 : 55,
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
          onTap: () async {
            if (!isTapped) {
              setState(() {
                isTapped = true;
              });

              showMaterialModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (context) => Container(
                  height: s.height / 2,
                  width: s.width,
                  decoration: BoxDecoration(
                    color: mainColor,
                    borderRadius: BorderRadius.circular(30)
                  ),
                  child: Column(
                    children: [
                      Container(height: 50, color: Colors.red,),
                      SingleChildScrollView(
                        controller: ModalScrollController.of(context),
                        child: Container(
                        ),
                      ),
                    ],
                  ),
                ),
              );

              setState(() {
                isTapped = false;
              });
            }
          },
          child: AnimatedDefaultTextStyle(
              style: TextStyle(
                  fontFamily: 'ClashDisplay', fontSize: 20, color: isPressed ? mainColor! : secondColor!, fontWeight: FontWeight.bold),
              duration: const Duration(milliseconds: 100),
              child: AnimatedContainer(
                duration: 100.ms,
                child: Center(
                    widthFactor: 1.3,
                    child: isTapped
                        ? const LoadingIndicator(indicatorType: Indicator.ballSpinFadeLoader)
                        : Text(cityName.text.isNotEmpty ? cityName.text : '               ')),
              ))),
    );
  }
}

