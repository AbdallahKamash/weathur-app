import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:weathur_app/choose_city.dart';
import 'package:weathur_app/length_measure.dart';
import 'package:weathur_app/save_button.dart';
import 'package:weathur_app/temp_toggle.dart';
import 'package:weathur_app/unit_toggle.dart';
import 'package:weathur_app/vars.dart';

import 'get_started_button.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with TickerProviderStateMixin {

  @override
  void initState() {
    setState(() {
      fss = forecastBox.get('forecast');
    });
    super.initState();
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
    bool wh = s.width.round() <= s.height.round();
    Animate.restartOnHotReload = true;
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (c, s) {
        if (welcomePageCon.page!.round() > 0) {
          welcomePageCon.previousPage(duration: 1.seconds, curve: Curves.easeInOutCubicEmphasized);
          setState(() {
            canPop = false;
          });
        } else {
          setState(() {
            canPop = true;
          });
        }
      },
      child: Scaffold(
        backgroundColor: mainColor,
        body: SafeArea(
          child: Animate(
            child: PageView(
              physics: const NeverScrollableScrollPhysics(),
              controller: welcomePageCon,
              children: [
                Flex(
                  direction: wh ? Axis.vertical : Axis.horizontal,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Stack(
                            children: [
                              Icon(
                                Icons.cloud,
                                size: s.width,
                                color: secondColor,
                              ).animate().slide(
                                  delay: 2000.ms,
                                  begin: const Offset(0, 0),
                                  end: const Offset(0, 0.1),
                                  duration: 1500.ms,
                                  curve: Curves.easeInOutCubicEmphasized),
                              Icon(
                                Icons.sunny,
                                size: s.width / 1.5,
                                color: secondColor,
                              ).animate().scale(delay: 3000.ms, curve: Curves.easeInOutCubicEmphasized).slide(
                                  delay: 2000.ms,
                                  begin: const Offset(0, 0),
                                  end: const Offset(0.5, 0.1),
                                  duration: 1500.ms,
                                  curve: Curves.easeInOutCubicEmphasized)
                            ],
                          )
                              .animate()
                              .scale(delay: 2000.ms, duration: 1500.ms, curve: Curves.easeInOutCubicEmphasized)
                              .slide(
                                  delay: 1500.ms,
                                  begin: const Offset(0, 1),
                                  end: const Offset(0, 0),
                                  duration: 1500.ms,
                                  curve: Curves.easeInOutCubicEmphasized)
                              .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 2000.ms, duration: 2000.ms, begin: 7, end: 0)
                              .shimmer(delay: 3500.ms, color: Colors.grey),
                        ),
                      ),
                    ),
                    FittedBox(
                      child: DefaultTextStyle(
                        style: TextStyle(color: secondColor, fontSize: 50, fontFamily: 'ClashDisplay', fontWeight: FontWeight.bold),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Welcome',
                            )
                                .animate()
                                .scale(delay: 300.ms, duration: 1000.ms, curve: Curves.easeInOutCubicEmphasized)
                                .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 300.ms, duration: 1500.ms, begin: 7, end: 0),
                            const Text(
                              'To',
                            )
                                .animate()
                                .scale(delay: 600.ms, duration: 1000.ms, curve: Curves.easeInOutCubicEmphasized)
                                .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 700.ms, duration: 1500.ms, begin: 7, end: 0),
                            const Text(
                              'Weather',
                            )
                                .animate()
                                .scale(delay: 900.ms, duration: 1000.ms, curve: Curves.easeInOutCubicEmphasized)
                                .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 1000.ms, duration: 1500.ms, begin: 7, end: 0),
                            const GetStartedButton()
                                .animate()
                                .scale(delay: 1500.ms, duration: 2000.ms, curve: Curves.easeInOutCubicEmphasized)
                                .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 1000.ms, duration: 2000.ms, begin: 7, end: 0)
                          ],
                        )
                            .animate()
                            .slide(begin: const Offset(0, 1), end: const Offset(0, 0), duration: 3.seconds, curve: Curves.easeInOutCubicEmphasized),
                      ),
                    ),
                  ],
                ).animate(onComplete: (ct) async {
                  ct.reset();
                  await ct.forward();
                }).shake(rotation: 0.005, curve: Curves.easeInOutCubicEmphasized, hz: 1, delay: 30.seconds, duration: 3000.ms),
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Flex(
                    direction: wh ? Axis.vertical : Axis.horizontal,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Center(
                          child: Text(
                            'Get Started',
                            style: TextStyle(fontSize: 40, color: secondColor!, fontWeight: FontWeight.bold),
                          )
                              .animate()
                              .scale(delay: 300.ms, duration: 1000.ms, curve: Curves.easeInOutCubicEmphasized)
                              .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 300.ms, duration: 1500.ms, begin: 7, end: 0)
                              .animate()
                              .slide(begin: const Offset(0, 1), end: const Offset(0, 0), duration: 3.seconds, curve: Curves.easeInOutCubicEmphasized),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Flex(
                          direction: Axis.vertical,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: const ChooseCity()
                                  .animate()
                                  .scale(delay: 600.ms, duration: 1000.ms, curve: Curves.easeInOutCubicEmphasized)
                                  .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 600.ms, duration: 1500.ms, begin: 7, end: 0)
                                  .animate()
                                  .slide(
                                      begin: const Offset(0, 1), end: const Offset(0, 0), duration: 3.seconds, curve: Curves.easeInOutCubicEmphasized),
                            ),
                            Flexible(
                              child: const UnitToggle()
                                  .animate()
                                  .scale(delay: 900.ms, duration: 1000.ms, curve: Curves.easeInOutCubicEmphasized)
                                  .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 900.ms, duration: 1500.ms, begin: 7, end: 0)
                                  .animate()
                                  .slide(
                                      begin: const Offset(0, 1), end: const Offset(0, 0), duration: 3.seconds, curve: Curves.easeInOutCubicEmphasized),
                            ),
                            Flexible(
                              child: const TempToggle()
                                  .animate()
                                  .scale(delay: 1200.ms, duration: 1000.ms, curve: Curves.easeInOutCubicEmphasized)
                                  .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 1200.ms, duration: 1500.ms, begin: 7, end: 0)
                                  .animate()
                                  .slide(
                                      begin: const Offset(0, 1), end: const Offset(0, 0), duration: 3.seconds, curve: Curves.easeInOutCubicEmphasized),
                            ),
                            Flexible(
                              child: const LengthToggle()
                                  .animate()
                                  .scale(delay: 1500.ms, duration: 1000.ms, curve: Curves.easeInOutCubicEmphasized)
                                  .blurXY(curve: Curves.easeInOutCubicEmphasized, delay: 1500.ms, duration: 1500.ms, begin: 7, end: 0)
                                  .animate()
                                  .slide(
                                      begin: const Offset(0, 1), end: const Offset(0, 0), duration: 3.seconds, curve: Curves.easeInOutCubicEmphasized),
                            ),
                            const SaveButton(load: false)
                          ],
                        ),
                      ),
                      // ToggleDarkMode()
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
