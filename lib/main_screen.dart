import 'dart:convert';
import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:weathur_app/config.dart';
import 'package:weathur_app/temp_graph_hours.dart';
import 'package:weathur_app/toast.dart';
import 'package:weathur_app/vars.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_svg/svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';
import 'package:percentages_with_animation/percentages_with_animation.dart';
import 'package:radial_progress/radial_progress.dart';
import 'package:weathur_app/forecast.dart' as fc;
import 'package:http/http.dart' as http;

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  @override
  void initState() {
    getForecast();
    super.initState();
  }

  Future<void> getForecast() async {
    coordinations = await Geolocator.getCurrentPosition();

    try {
      final response = await http.get(Uri.parse(
          'https://api.weatherapi.com/v1/forecast.json?key=$weatherApiKey&q=${coordinations?.latitude},${coordinations?.longitude}&days=5&aqi=yes&alerts=no'));
      if (response.statusCode == 200) {
        await forecastBox.put('forecast', fc.Forecast.fromMap(jsonDecode(response.body)));
        fss = forecastBox.get('forecast');
        if (fss != null) {
          setState(() {
            fss = forecastBox.get('forecast');
          });
        } else {
          showToast('ERROR!_FX0x0F\$\$012a0');
        }
      }
    } catch (e) {
      showToast('Connection Problem, try again');
      setState(() {
        fss = forecastBox.get('forecast');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = MediaQuery.sizeOf(context);
    bool wh = s.width.round() <= s.height.round();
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

    Widget tiles(index, ctx) {
      switch (index) {
        case 0:
          return TempGraphHours();
        case 1:
          return RadialProgressWidget(
            diameter: 200,
            percent: 8 / 11,
            bgLineColor: secondColor!.withOpacity(0.08),
            progressLineWidth: 13,
            progressLineColors: [secondColor!],
            startAngle: StartAngle.top,
            centerChild: Text(
              'UV  ${fss!.current.uv.round()}',
              maxLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        case 2:
          return Stack(
            alignment: Alignment.center,
            children: [
              FittedBox(
                  child: Icon(
                    Icons.water_drop_rounded,
                    color: secondColor!.withOpacity(0.08),
                    size: 200,
                  )),
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Humidity'),
                  Text(
                    '${fss!.current.humidity.round()}%',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
                  )
                ],
              ),
            ],
          );
        case 3:
          return directionArrow();
        case 4:
          return InkWell(
            splashColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            onTap: () {
              showMaterialModalBottomSheet(
                context: ctx,
                backgroundColor: Colors.transparent,
                builder: (context) => Container(
                  decoration: BoxDecoration(color: mainColor, borderRadius: BorderRadius.circular(30)),
                  child: Column(
                    children: [
                      Container(
                        height: 50,
                        color: Colors.red,
                      ),
                      SingleChildScrollView(
                        controller: ModalScrollController.of(context),
                        child: Container(),
                      ),
                    ],
                  ),
                ),
              );
            },
            child: Stack(
              alignment: Alignment.bottomLeft,
              children: [
                Icon(
                  Symbols.expand_more_rounded,
                  size: 12,
                  weight: 700,
                  opticalSize: 20,
                  color: secondColor!.withOpacity(0.3),
                ),
                RadialProgressWidget(
                  diameter: 200,
                  percent: fss!.current.airQuality['us-epa-index']! / 6,
                  bgLineColor: secondColor!.withOpacity(0.08),
                  progressLineWidth: 13,
                  progressLineColors: [secondColor!],
                  startAngle: StartAngle.top,
                  centerChild: Text(
                    'AQI \n lvl ${fss!.current.airQuality['us-epa-index']!.round()}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );
        case 5:
          return Text('dsafsdfd');
        default:
          return const Text('Hello');
      }
    }

    return SafeArea(
      child: Scaffold(
          backgroundColor: mainColor,
          body: Container(
            padding: const EdgeInsets.all(8.0),
            width: s.width,
            height: s.height,
            child: RefreshIndicator.adaptive(
              onRefresh: () async {
                await getForecast();
              },
              backgroundColor: mainColor,
              color: secondColor,
              triggerMode: RefreshIndicatorTriggerMode.anywhere,

              child: Stack(
                children: [
                  for (int i = 0; i < 20; i++) clouds(),
                  Flex(
                    direction: wh ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SvgPicture.asset(
                              'assets/SVGs/Asset 1testsun.svg',
                              color: secondColor!.withOpacity(1),
                              fit: BoxFit.contain,
                            ).animate(onComplete: (ct) {
                              ct.repeat();
                            }).rotate(duration: 5.minutes, begin: 0, end: 1, curve: Curves.linear),
                            Flex(
                              direction: Axis.vertical,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                    child: AutoSizeText(
                                  fss!.location.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: mainColor,
                                  ),
                                )),
                                Flexible(
                                    child: AutoSizeText(
                                  '${tempType == 1 ? '${fss!.current.tempC.round()}C' : '${fss!.current.tempF.round()}F'}°',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 60,
                                    color: mainColor,
                                  ),
                                )),
                                Flexible(
                                    child: AutoSizeText(
                                  fss!.current.condition.text,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 20,
                                    color: mainColor,
                                  ),
                                )),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                          child: Flex(
                        direction: Axis.vertical,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Expanded(
                              child: GridView.custom(
                            gridDelegate: SliverQuiltedGridDelegate(
                              crossAxisCount: 4,
                              mainAxisSpacing: 4,
                              crossAxisSpacing: 4,
                              repeatPattern: QuiltedGridRepeatPattern.inverted,
                              pattern: [
                                const QuiltedGridTile(1, 4),
                                const QuiltedGridTile(1, 1),
                                const QuiltedGridTile(1, 1),
                                const QuiltedGridTile(1, 1),
                                const QuiltedGridTile(1, 1),
                                const QuiltedGridTile(1, 3),
                                const QuiltedGridTile(1, 1),
                              ],
                            ),
                            childrenDelegate: SliverChildBuilderDelegate(
                              childCount: 10,
                              (context, index) {
                                return DefaultTextStyle(
                                  style: TextStyle(color: secondColor, fontFamily: 'ClashDisplay'),
                                  child: Container(
                                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: secondColor!.withOpacity(0.05)),
                                    child: Center(
                                        child: Padding(
                                      padding: const EdgeInsets.all(10.0),
                                      child: tiles(index, context),
                                    )),
                                  ),
                                );
                              },
                            ),
                          )),
                        ],
                      )),
                    ],
                  )
                ],
              ),
            ),
          )),
    );
  }
}

Widget clouds() {
  double getRandomDouble(double low, double high) {
    double randomNumber = Random().nextDouble() * (high - low) + low;
    return double.parse(randomNumber.toStringAsFixed(2));
  }

  final x = getRandomDouble(-1, 1);
  return Transform.scale(
    scale: getRandomDouble(0.1, 0.4),
    child: SvgPicture.asset('assets/SVGs/Asset 3testcolud.svg', color: secondColor!.withOpacity(0.08)),
  ).animate(onComplete: (ct) {
    ct.repeat();
  }).slide(
      begin: Offset(getRandomDouble(-1.5, -0.9), x),
      end: Offset(getRandomDouble(1.6, 1.9), x),
      duration: getRandomDouble(30, 90).seconds,
      delay: getRandomDouble(0, 30).seconds,
      curve: Curves.linear);
}

Widget directionArrow() {
  return Stack(
    alignment: Alignment.center,
    children: [
      Transform.rotate(
        angle: (-45 + fss!.current.windDegree) * pi / 180,
        child: Opacity(
          opacity: 0.08,
          child: Transform.scale(
            scale: 0.8,
            child: SvgPicture.asset(
              'assets/SVGs/Asset 7navArrow1.svg',
              color: secondColor,
            ),
          ),
        ),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Wind',
            textAlign: TextAlign.center,
          ),
          Text(
            fss!.current.windDir,
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
          ),
          Text(
            '${fss!.current.windDegree}°',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      )
    ],
  );
}
