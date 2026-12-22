import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:weathur_app/config.dart';
import 'package:weathur_app/toast.dart';
import 'package:weathur_app/vars.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:weathur_app/forecast.dart' as fc;

class GetStartedButton extends StatefulWidget {
  const GetStartedButton({super.key});

  @override
  State<GetStartedButton> createState() => _GetStartedButtonState();
}

class _GetStartedButtonState extends State<GetStartedButton> {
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
          onTap: () async {
            if (!isTapped) {
              setState(() {
                isTapped = true;
              });
              per = await Geolocator.checkPermission();
              if (per == LocationPermission.denied) {
                per = await Geolocator.requestPermission();
              }
              if (per == LocationPermission.denied) {
                showToast('Location is needed to use the app');
              } else {
                coordinations = await Geolocator.getCurrentPosition();

                setState(() {
                  fss = null;
                });
                try {
                  final response = await http.get(Uri.parse(
                      'https://api.weatherapi.com/v1/forecast.json?key=$weatherApiKey&q=${coordinations?.latitude},${coordinations?.longitude}&days=5&aqi=yes&alerts=no'));
                  if (response.statusCode == 200) {
                    await forecastBox.put('forecast', fc.Forecast.fromMap(jsonDecode(response.body)));
                    setState(() {
                      fss = forecastBox.get('forecast');
                      cityName.text = fss!.location.name;
                    });
                    if (fss != null) {
                      welcomePageCon.nextPage(duration: 1000.ms, curve: Curves.easeInOutCubicEmphasized);
                    } else {
                      showToast('ERROR!_FX0x0F\$\$012a0');
                    }
                  }
                } catch (e) {
                  showToast('Connection Problem, try again');
                }
              }

              if (per == LocationPermission.deniedForever) {
                showToast('Activate location for this app');
                Geolocator.openLocationSettings();
              }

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
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AnimatedDefaultTextStyle(
                        style: TextStyle(
                            fontFamily: 'ClashDisplay', fontSize: 20, color: isPressed ? mainColor! : secondColor!, fontWeight: FontWeight.bold),
                        duration: const Duration(milliseconds: 100),
                        child: const Flexible(child: Text('Get Started'))),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 20,
                      color: isPressed ? mainColor! : secondColor!,
                    )
                  ],
                )),
    );
  }
}
