import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/vars.dart';

Widget weatherCarousel(Size s) {
  return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(30),
      constraints: const BoxConstraints(),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(36),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              //iconImage(fss!.current.condition.icon, 0.5),
              FittedBox(
                fit: BoxFit.fitWidth,
                child: Text(
                  '${fss!.current.tempC}°',
                  style: const TextStyle(fontSize: 120),
                ),
              ),
              Text(
                'Feels Like:   ${fss!.current.feelslikeC}°',
                style: const TextStyle(fontSize: 20),
              ),
              Text(
                fss!.current.condition.text,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Flex(
              direction: s.width > 350 ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    const Opacity(
                      opacity: 0.7,
                      child: Text(
                        'Humidity',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      '${fss!.current.humidity}%',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Opacity(
                      opacity: 0.7,
                      child: Text(
                        'Wind',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${fss!.current.windKph}',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const Text(
                          ' km/h',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Opacity(
                      opacity: 0.7,
                      child: Text(
                        'Visibility',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${fss!.current.visKm}',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const Text(
                          ' km',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),

              ],
            ),
          ),
        ],
      ));
}
