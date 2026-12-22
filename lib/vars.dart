import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive/hive.dart';
import 'forecast.dart' as fc;

late Box forecastBox;
fc.Forecast? fss;
late List cities;
int themeMode = 2;
int unitType = 1;
int tempType = 1;
int lengthType = 1;

Map navList = {
  // Cardinal Directions
  "N": 0.0,
  "E": 90.0,
  "S": 180.0,
  "W": 270.0,
  // Intercardinal Directions
  "NE": 45.0,
  "SE": 135.0,
  "SW": 225.0,
  "NW": 315.0,
  // Secondary Intercardinal Directions
  "NNE": 22.5,
  "ENE": 67.5,
  "ESE": 112.5,
  "SSE": 157.5,
  "SSW": 202.5,
  "WSW": 247.5,
  "WNW": 292.5,
  "NNW": 337.5,
};

LocationPermission? per;
Position? coordinations;

PageController welcomePageCon = PageController(initialPage: 0);
bool canPop = false;


Color hCC1 = const Color(0xFFF7F7F7);
Color hCC2 = const Color(0xFF1C1C20);

//whites - blacks
//d4e4e8 - 2b1b17 ok
//cbcbcb - 343434 ok
//d3cdd8 - 2c3227 no
//ccc2cf - 333d30 no
//bfbfbf - 404040 meh
//cfcfcf - 202020 ok


Color? mainColor;
Color? secondColor;

TextEditingController citySearch = TextEditingController(text: cityName.text);
TextEditingController cityName = TextEditingController(text: '');
