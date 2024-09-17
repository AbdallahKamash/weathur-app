import 'package:flutter/material.dart';
import 'package:weathur_app/config.dart';
import 'package:weathur_app/temp_graph_hours.dart';
import 'package:weathur_app/toast.dart';
import 'package:weathur_app/weather_carousel.dart';
import 'package:loading_indicator/loading_indicator.dart';
import 'vars.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:weathur_app/forecast.dart' as fc;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  
  Future<void> getData() async {
    await Future.delayed(const Duration(milliseconds: 150), () {});

    try {
      final response = await http
          .get(Uri.parse('https://api.weatherapi.com/v1/forecast.json?key=$weatherApiKey&q=${fss!.location.name}&days=5&aqi=yes&alerts=no'));
      if (response.statusCode == 200) {
        await forecastBox.put('forecast', fc.Forecast.fromMap(jsonDecode(response.body)));
      }
    } catch (e) {
      setState(() {
        fss = forecastBox.get('forecast');
      });
      showToast('No Connection');
    }

  }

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

    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: 1500,
            height: 1500,
            decoration: BoxDecoration(
              gradient:
              RadialGradient(radius: 2, center: Alignment.bottomRight, colors: [const Color.fromRGBO(90, 155, 210, 0.5), mainColor!]),
            ),
          ),
          Center(
              child: fss != null ? RefreshIndicator.adaptive(
                  backgroundColor: Colors.blue.shade900.withOpacity(0.1),
                  color: mainColor,
                  onRefresh: () async {
                    getData();
                  },
                  child: DefaultTextStyle(
                    style: const TextStyle(fontFamily: 'mainfont', fontWeight: FontWeight.bold),
                    child: ListView(children: [
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              fss!.location.name,
                              style: const TextStyle(fontSize: 26),
                            ), //TODO: dropdown city select (ShowDialog)
                            InkWell(
                              splashColor: Colors.transparent,
                              splashFactory: NoSplash.splashFactory,
                              onTap: () {},
                              child: const Image(
                                width: 26,
                                color: Colors.white,
                                image: AssetImage('assets/PNGs/main_menu.png'),
                              ),
                            )
                          ],
                        ),
                      ),
                      weatherCarousel(s),
                      //tempGraphHours(s),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (int i = 23; i > DateTime
                                .now()
                                .hour; i--)
                              Padding(
                                padding: EdgeInsets.fromLTRB(i == 23 ? 10 : 5, 10, i == DateTime
                                    .now()
                                    .hour + 1 ? 10 : 5, 10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () {
                                    //TODO: dialog
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.05), borderRadius: BorderRadius.circular(20)),
                                    child: Padding(
                                      padding: const EdgeInsets.all(15.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text('${((24 + DateTime
                                              .now()
                                              .hour) - i)}:00 ${((24 + DateTime
                                              .now()
                                              .hour) - i) > 12 ? 'PM' : 'AM'}'),
                                          // iconImage(fss!.forecast.forecastday[0].hour[((24 + DateTime
                                          //     .now()
                                          //     .hour) - i)].condition.icon, 1),
                                          Text(fss!.forecast.forecastday[0].hour[((24 + DateTime
                                              .now()
                                              .hour) - i)].condition.text),
                                          Text(
                                            '${fss!.forecast.forecastday[0].hour[((24 + DateTime
                                                .now()
                                                .hour) - i)].tempC}°',
                                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              )
                          ],
                        ),
                      )
                    ]),
                  )) : const LoadingIndicator(indicatorType: Indicator.ballSpinFadeLoader)),
        ],
      ),
    );
  }
}
