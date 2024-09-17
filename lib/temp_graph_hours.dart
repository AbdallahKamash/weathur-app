import 'package:chart_sparkline/chart_sparkline.dart';
import 'package:flutter/material.dart';
import 'package:weathur_app/vars.dart';
import 'package:intl/intl.dart';

class TempGraphHours extends StatefulWidget {
  const TempGraphHours({super.key});

  @override
  State<TempGraphHours> createState() => _TempGraphHoursState();
}

class _TempGraphHoursState extends State<TempGraphHours> {
  @override
  Widget build(BuildContext context) {
    List<double> temps = [];
    List<String> hours = [];
    List<String> icons = [];
    List<Color> tempsGrad = [];
    List<int> rainChance = [];

    for (int i = DateTime.now().hour + 1; i < 24; i++) {
      temps.add(tempType == 1 ? fss!.forecast.forecastday[0].hour[i].tempC : fss!.forecast.forecastday[0].hour[i].tempF);
      rainChance.add(fss!.forecast.forecastday[0].hour[i].chanceOfRain);
      icons.add(fss!.forecast.forecastday[0].hour[i].condition.icon);
      hours.add(DateFormat('h a').format(DateTime.parse(fss!.forecast.forecastday[0].hour[i].time)));
      tempsGrad.add(secondColor!);
    }
    int j = temps.length;
    for (int i = 0; i < (24 - j); i++) {
      temps.add(tempType == 1 ? fss!.forecast.forecastday[1].hour[i].tempC : fss!.forecast.forecastday[0].hour[i].tempF);
      rainChance.add(fss!.forecast.forecastday[1].hour[i].chanceOfRain);
      icons.add(fss!.forecast.forecastday[1].hour[i].condition.icon);
      hours.add(DateFormat('h a').format(DateTime.parse(fss!.forecast.forecastday[1].hour[i].time)));
      tempsGrad.add(secondColor!);
      //   tempsGrad.add((i >= 7 && i < 19)
      //       ? Colors.yellow
      //       : (i >= 4 || i >= 19)
      //           ? Colors.yellow.shade100
      //           : Colors.blue.shade200);
    }


    Widget graph() {
      return Container(
        height: 20,
        width: 60 * 23,
        margin: const EdgeInsets.only(left: 30, top: 5, bottom: 5),
        child: Center(
            child: Sparkline(
              lineGradient: LinearGradient(colors: tempsGrad),
              data: temps,
              pointsMode: PointsMode.all,
              pointSize: 8,
              lineWidth: 2,
              pointColor: secondColor!,
            )),
      );
    }

    return Container(
      child: ShaderMask(
        shaderCallback: (Rect rect) {
          return LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [secondColor!, secondColor!.withOpacity(0), Colors.transparent, secondColor!],
            stops: const [0.0, 0.05, 0.95, 1.0],
          ).createShader(rect);
        },
        blendMode: BlendMode.dstOut,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Flex(
            direction: Axis.vertical,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              // Row(
              //   children: [
              //     for (int i = 0; i < temps.length; i++)
              //       Flex(
              //         direction: Axis.horizontal,
              //         crossAxisAlignment: CrossAxisAlignment.center,
              //         mainAxisAlignment: MainAxisAlignment.center,
              //         children: [
              //           Flexible(
              //             child: Text(
              //               hours[i],
              //               style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: secondColor!),
              //             ),
              //           ),
              //           Flexible(child: iconImage(icons[i], 1)),
              //           Flexible(
              //             child: Text(
              //               '${temps[i].round()}°',
              //               style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              //             ),
              //           ),
              //         ],
              //       ),
              //   ],
              // ),

              Flex(
                direction: Axis.horizontal,
                children: [
                  for (int i = 0; i < temps.length; i++)
                    Container(
                      width: 60,
                      child: Center(
                        child: Text(
                          hours[i],
                          style: TextStyle(fontWeight: FontWeight.w400, color: secondColor!),
                        ),
                      ),
                    )
                ],
              ),
              Flex(
                direction: Axis.horizontal,
                children: [
                  for (int i = 0; i < temps.length; i++)
                    Container(
                      width: 60,
                      child: Center(
                        child: Text(
                          '${temps[i].round()}°',
                          style: TextStyle(fontWeight: FontWeight.w600, color: secondColor!),
                        ),
                      ),
                    )
                ],
              ),
              // Flex(
              //   direction: Axis.horizontal,
              //   children: [
              //     for (int i = 0; i < temps.length; i++)
              //       Container(
              //         width: 60,
              //         child: Center(
              //           child: Icon(Icons.ac_unit, color: secondColor, size: 30,),
              //         ),
              //       )
              //   ],
              // ),

              graph(),
              // Flex(
              //   direction: Axis.horizontal,
              //   children: [
              //     for (int i = 0; i < temps.length; i++)
              //       SizedBox(
              //           width: 60,
              //           child: Row(
              //             crossAxisAlignment: CrossAxisAlignment.center,
              //             mainAxisAlignment: MainAxisAlignment.center,
              //             children: [
              //               Text('${rainChance[i]}%', style: TextStyle(fontWeight: FontWeight.w500, color: secondColor!)),
              //             ],
              //           )),
              //   ],
              // ),
            ],
          ),
        ),
      ),
    );
  }
}

