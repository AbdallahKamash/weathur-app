import 'package:hive/hive.dart';
import 'dart:convert';

part 'forecast.g.dart';

@HiveType(typeId: 1)
class Forecast {
  @HiveField(1)
  Location location;
  @HiveField(2)
  Current current;
  @HiveField(3)
  ForecastClass forecast;

  Forecast({
    required this.location,
    required this.current,
    required this.forecast,
  });

  factory Forecast.fromJson(String str) => Forecast.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory Forecast.fromMap(Map<String, dynamic> json) => Forecast(
    location: Location.fromMap(json["location"]),
    current: Current.fromMap(json["current"]),
    forecast: ForecastClass.fromMap(json["forecast"]),
  );

  Map<String, dynamic> toMap() => {
    "location": location.toMap(),
    "current": current.toMap(),
    "forecast": forecast.toMap(),
  };
}

@HiveType(typeId: 2)
class Current {
  @HiveField(1)
  int lastUpdatedEpoch;
  @HiveField(2)
  String lastUpdated;
  @HiveField(3)
  double tempC;
  @HiveField(4)
  double tempF;
  @HiveField(5)
  int isDay;
  @HiveField(6)
  CurrentCondition condition;
  @HiveField(7)
  double windMph;
  @HiveField(8)
  double windKph;
  @HiveField(9)
  int windDegree;
  @HiveField(10)
  String windDir;
  @HiveField(11)
  double pressureMb;
  @HiveField(12)
  double pressureIn;
  @HiveField(13)
  double precipMm;
  @HiveField(14)
  double precipIn;
  @HiveField(15)
  int humidity;
  @HiveField(16)
  int cloud;
  @HiveField(17)
  double feelslikeC;
  @HiveField(18)
  double feelslikeF;
  @HiveField(19)
  double windchillC;
  @HiveField(20)
  double windchillF;
  @HiveField(21)
  double heatindexC;
  @HiveField(22)
  double heatindexF;
  @HiveField(23)
  double dewpointC;
  @HiveField(24)
  double dewpointF;
  @HiveField(25)
  double visKm;
  @HiveField(26)
  double visMiles;
  @HiveField(27)
  double uv;
  @HiveField(28)
  double gustMph;
  @HiveField(29)
  double gustKph;
  @HiveField(30)
  Map<String, double> airQuality;

  Current({
    required this.lastUpdatedEpoch,
    required this.lastUpdated,
    required this.tempC,
    required this.tempF,
    required this.isDay,
    required this.condition,
    required this.windMph,
    required this.windKph,
    required this.windDegree,
    required this.windDir,
    required this.pressureMb,
    required this.pressureIn,
    required this.precipMm,
    required this.precipIn,
    required this.humidity,
    required this.cloud,
    required this.feelslikeC,
    required this.feelslikeF,
    required this.windchillC,
    required this.windchillF,
    required this.heatindexC,
    required this.heatindexF,
    required this.dewpointC,
    required this.dewpointF,
    required this.visKm,
    required this.visMiles,
    required this.uv,
    required this.gustMph,
    required this.gustKph,
    required this.airQuality,
  });

  factory Current.fromJson(String str) => Current.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory Current.fromMap(Map<String, dynamic> json) => Current(
    lastUpdatedEpoch: json["last_updated_epoch"],
    lastUpdated: json["last_updated"],
    tempC: json["temp_c"].toDouble(),
    tempF: json["temp_f"].toDouble(),
    isDay: json["is_day"],
    condition: CurrentCondition.fromMap(json["condition"]),
    windMph: json["wind_mph"].toDouble(),
    windKph: json["wind_kph"].toDouble(),
    windDegree: json["wind_degree"],
    windDir: json["wind_dir"],
    pressureMb: json["pressure_mb"].toDouble(),
    pressureIn: json["pressure_in"].toDouble(),
    precipMm: json["precip_mm"].toDouble(),
    precipIn: json["precip_in"].toDouble(),
    humidity: json["humidity"],
    cloud: json["cloud"],
    feelslikeC: json["feelslike_c"].toDouble(),
    feelslikeF: json["feelslike_f"].toDouble(),
    windchillC: json["windchill_c"].toDouble(),
    windchillF: json["windchill_f"].toDouble(),
    heatindexC: json["heatindex_c"].toDouble(),
    heatindexF: json["heatindex_f"].toDouble(),
    dewpointC: json["dewpoint_c"].toDouble(),
    dewpointF: json["dewpoint_f"].toDouble(),
    visKm: json["vis_km"].toDouble(),
    visMiles: json["vis_miles"].toDouble(),
    uv: json["uv"].toDouble(),
    gustMph: json["gust_mph"].toDouble(),
    gustKph: json["gust_kph"].toDouble(),
    airQuality: Map.from(json["air_quality"]).map((k, v) => MapEntry<String, double>(k, v.toDouble())),
  );

  Map<String, dynamic> toMap() => {
    "last_updated_epoch": lastUpdatedEpoch,
    "last_updated": lastUpdated,
    "temp_c": tempC,
    "temp_f": tempF,
    "is_day": isDay,
    "condition": condition.toMap(),
    "wind_mph": windMph,
    "wind_kph": windKph,
    "wind_degree": windDegree,
    "wind_dir": windDir,
    "pressure_mb": pressureMb,
    "pressure_in": pressureIn,
    "precip_mm": precipMm,
    "precip_in": precipIn,
    "humidity": humidity,
    "cloud": cloud,
    "feelslike_c": feelslikeC,
    "feelslike_f": feelslikeF,
    "windchill_c": windchillC,
    "windchill_f": windchillF,
    "heatindex_c": heatindexC,
    "heatindex_f": heatindexF,
    "dewpoint_c": dewpointC,
    "dewpoint_f": dewpointF,
    "vis_km": visKm,
    "vis_miles": visMiles,
    "uv": uv,
    "gust_mph": gustMph,
    "gust_kph": gustKph,
    "air_quality": Map.from(airQuality).map((k, v) => MapEntry<String, dynamic>(k, v)),
  };
}

@HiveType(typeId: 3)
class CurrentCondition {
  @HiveField(1)
  String text;
  @HiveField(2)
  String icon;
  @HiveField(3)
  int code;

  CurrentCondition({
    required this.text,
    required this.icon,
    required this.code,
  });

  factory CurrentCondition.fromJson(String str) => CurrentCondition.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory CurrentCondition.fromMap(Map<String, dynamic> json) => CurrentCondition(
    text: json["text"],
    icon: json["icon"],
    code: json["code"],
  );

  Map<String, dynamic> toMap() => {
    "text": text,
    "icon": icon,
    "code": code,
  };
}

@HiveType(typeId: 4)
class ForecastClass {
  @HiveField(1)
  List<Forecastday> forecastday;

  ForecastClass({
    required this.forecastday,
  });

  factory ForecastClass.fromJson(String str) => ForecastClass.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory ForecastClass.fromMap(Map<String, dynamic> json) => ForecastClass(
    forecastday: List<Forecastday>.from(json["forecastday"].map((x) => Forecastday.fromMap(x))),
  );

  Map<String, dynamic> toMap() => {
    "forecastday": List<dynamic>.from(forecastday.map((x) => x.toMap())),
  };
}

@HiveType(typeId: 5)
class Forecastday {
  @HiveField(1)
  DateTime date;
  @HiveField(2)
  int dateEpoch;
  @HiveField(3)
  Day day;
  @HiveField(4)
  Astro astro;
  @HiveField(5)
  List<Hour> hour;

  Forecastday({
    required this.date,
    required this.dateEpoch,
    required this.day,
    required this.astro,
    required this.hour,
  });

  factory Forecastday.fromJson(String str) => Forecastday.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory Forecastday.fromMap(Map<String, dynamic> json) => Forecastday(
    date: DateTime.parse(json["date"]),
    dateEpoch: json["date_epoch"],
    day: Day.fromMap(json["day"]),
    astro: Astro.fromMap(json["astro"]),
    hour: List<Hour>.from(json["hour"].map((x) => Hour.fromMap(x))),
  );

  Map<String, dynamic> toMap() => {
    "date": "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
    "date_epoch": dateEpoch,
    "day": day.toMap(),
    "astro": astro.toMap(),
    "hour": List<dynamic>.from(hour.map((x) => x.toMap())),
  };
}

@HiveType(typeId: 6)
class Astro {
  @HiveField(1)
  String sunrise;
  @HiveField(2)
  String sunset;
  @HiveField(3)
  String moonrise;
  @HiveField(4)
  String moonset;
  @HiveField(5)
  String moonPhase;
  @HiveField(6)
  int moonIllumination;
  @HiveField(7)
  int isMoonUp;
  @HiveField(8)
  int isSunUp;

  Astro({
    required this.sunrise,
    required this.sunset,
    required this.moonrise,
    required this.moonset,
    required this.moonPhase,
    required this.moonIllumination,
    required this.isMoonUp,
    required this.isSunUp,
  });

  factory Astro.fromJson(String str) => Astro.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory Astro.fromMap(Map<String, dynamic> json) => Astro(
    sunrise: json["sunrise"],
    sunset: json["sunset"],
    moonrise: json["moonrise"],
    moonset: json["moonset"],
    moonPhase: json["moon_phase"],
    moonIllumination: json["moon_illumination"],
    isMoonUp: json["is_moon_up"],
    isSunUp: json["is_sun_up"],
  );

  Map<String, dynamic> toMap() => {
    "sunrise": sunrise,
    "sunset": sunset,
    "moonrise": moonrise,
    "moonset": moonset,
    "moon_phase": moonPhase,
    "moon_illumination": moonIllumination,
    "is_moon_up": isMoonUp,
    "is_sun_up": isSunUp,
  };
}

@HiveType(typeId: 7)
class Day {
  @HiveField(1)
  double maxtempC;
  @HiveField(2)
  double maxtempF;
  @HiveField(3)
  double mintempC;
  @HiveField(4)
  double mintempF;
  @HiveField(5)
  double avgtempC;
  @HiveField(6)
  double avgtempF;
  @HiveField(7)
  double maxwindMph;
  @HiveField(8)
  double maxwindKph;
  @HiveField(9)
  double totalprecipMm;
  @HiveField(10)
  double totalprecipIn;
  @HiveField(11)
  double totalsnowCm;
  @HiveField(12)
  double avgvisKm;
  @HiveField(13)
  double avgvisMiles;
  @HiveField(14)
  int avghumidity;
  @HiveField(15)
  int dailyWillItRain;
  @HiveField(16)
  int dailyChanceOfRain;
  @HiveField(17)
  int dailyWillItSnow;
  @HiveField(18)
  int dailyChanceOfSnow;
  @HiveField(19)
  DayCondition condition;
  @HiveField(20)
  double uv;

  Day({
    required this.maxtempC,
    required this.maxtempF,
    required this.mintempC,
    required this.mintempF,
    required this.avgtempC,
    required this.avgtempF,
    required this.maxwindMph,
    required this.maxwindKph,
    required this.totalprecipMm,
    required this.totalprecipIn,
    required this.totalsnowCm,
    required this.avgvisKm,
    required this.avgvisMiles,
    required this.avghumidity,
    required this.dailyWillItRain,
    required this.dailyChanceOfRain,
    required this.dailyWillItSnow,
    required this.dailyChanceOfSnow,
    required this.condition,
    required this.uv,
  });

  factory Day.fromJson(String str) => Day.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory Day.fromMap(Map<String, dynamic> json) => Day(
    maxtempC: json["maxtemp_c"].toDouble(),
    maxtempF: json["maxtemp_f"].toDouble(),
    mintempC: json["mintemp_c"].toDouble(),
    mintempF: json["mintemp_f"].toDouble(),
    avgtempC: json["avgtemp_c"].toDouble(),
    avgtempF: json["avgtemp_f"].toDouble(),
    maxwindMph: json["maxwind_mph"].toDouble(),
    maxwindKph: json["maxwind_kph"].toDouble(),
    totalprecipMm: json["totalprecip_mm"].toDouble(),
    totalprecipIn: json["totalprecip_in"].toDouble(),
    totalsnowCm: json["totalsnow_cm"].toDouble(),
    avgvisKm: json["avgvis_km"].toDouble(),
    avgvisMiles: json["avgvis_miles"].toDouble(),
    avghumidity: json["avghumidity"],
    dailyWillItRain: json["daily_will_it_rain"],
    dailyChanceOfRain: json["daily_chance_of_rain"],
    dailyWillItSnow: json["daily_will_it_snow"],
    dailyChanceOfSnow: json["daily_chance_of_snow"],
    condition: DayCondition.fromMap(json["condition"]),
    uv: json["uv"].toDouble(),
  );

  Map<String, dynamic> toMap() => {
    "maxtemp_c": maxtempC,
    "maxtemp_f": maxtempF,
    "mintemp_c": mintempC,
    "mintemp_f": mintempF,
    "avgtemp_c": avgtempC,
    "avgtemp_f": avgtempF,
    "maxwind_mph": maxwindMph,
    "maxwind_kph": maxwindKph,
    "totalprecip_mm": totalprecipMm,
    "totalprecip_in": totalprecipIn,
    "totalsnow_cm": totalsnowCm,
    "avgvis_km": avgvisKm,
    "avgvis_miles": avgvisMiles,
    "avghumidity": avghumidity,
    "daily_will_it_rain": dailyWillItRain,
    "daily_chance_of_rain": dailyChanceOfRain,
    "daily_will_it_snow": dailyWillItSnow,
    "daily_chance_of_snow": dailyChanceOfSnow,
    "condition": condition.toMap(),
    "uv": uv,
  };
}

@HiveType(typeId: 8)
class DayCondition {
  @HiveField(1)
  String text;
  @HiveField(2)
  String icon;
  @HiveField(3)
  int code;

  DayCondition({
    required this.text,
    required this.icon,
    required this.code,
  });

  factory DayCondition.fromJson(String str) => DayCondition.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory DayCondition.fromMap(Map<String, dynamic> json) => DayCondition(
    text: json["text"],
    icon: json["icon"],
    code: json["code"],
  );

  Map<String, dynamic> toMap() => {
    "text": text,
    "icon": icon,
    "code": code,
  };
}

@HiveType(typeId: 9)
class Hour {
  @HiveField(1)
  int timeEpoch;
  @HiveField(2)
  String time;
  @HiveField(3)
  double tempC;
  @HiveField(4)
  double tempF;
  @HiveField(5)
  int isDay;
  @HiveField(6)
  DayCondition condition;
  @HiveField(7)
  double windMph;
  @HiveField(8)
  double windKph;
  @HiveField(9)
  int windDegree;
  @HiveField(10)
  String windDir;
  @HiveField(11)
  double pressureMb;
  @HiveField(12)
  double pressureIn;
  @HiveField(13)
  double precipMm;
  @HiveField(14)
  double precipIn;
  @HiveField(15)
  double snowCm;
  @HiveField(16)
  int humidity;
  @HiveField(17)
  int cloud;
  @HiveField(18)
  double feelslikeC;
  @HiveField(19)
  double feelslikeF;
  @HiveField(20)
  double windchillC;
  @HiveField(21)
  double windchillF;
  @HiveField(22)
  double heatindexC;
  @HiveField(23)
  double heatindexF;
  @HiveField(24)
  double dewpointC;
  @HiveField(25)
  double dewpointF;
  @HiveField(26)
  int willItRain;
  @HiveField(27)
  int chanceOfRain;
  @HiveField(28)
  int willItSnow;
  @HiveField(29)
  int chanceOfSnow;
  @HiveField(30)
  double visKm;
  @HiveField(31)
  double visMiles;
  @HiveField(32)
  double gustMph;
  @HiveField(33)
  double gustKph;
  @HiveField(34)
  double uv;

  Hour({
    required this.timeEpoch,
    required this.time,
    required this.tempC,
    required this.tempF,
    required this.isDay,
    required this.condition,
    required this.windMph,
    required this.windKph,
    required this.windDegree,
    required this.windDir,
    required this.pressureMb,
    required this.pressureIn,
    required this.precipMm,
    required this.precipIn,
    required this.snowCm,
    required this.humidity,
    required this.cloud,
    required this.feelslikeC,
    required this.feelslikeF,
    required this.windchillC,
    required this.windchillF,
    required this.heatindexC,
    required this.heatindexF,
    required this.dewpointC,
    required this.dewpointF,
    required this.willItRain,
    required this.chanceOfRain,
    required this.willItSnow,
    required this.chanceOfSnow,
    required this.visKm,
    required this.visMiles,
    required this.gustMph,
    required this.gustKph,
    required this.uv,
  });

  factory Hour.fromJson(String str) => Hour.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory Hour.fromMap(Map<String, dynamic> json) => Hour(
    timeEpoch: json["time_epoch"],
    time: json["time"],
    tempC: json["temp_c"].toDouble(),
    tempF: json["temp_f"].toDouble(),
    isDay: json["is_day"],
    condition: DayCondition.fromMap(json["condition"]),
    windMph: json["wind_mph"].toDouble(),
    windKph: json["wind_kph"].toDouble(),
    windDegree: json["wind_degree"],
    windDir: json["wind_dir"],
    pressureMb: json["pressure_mb"].toDouble(),
    pressureIn: json["pressure_in"].toDouble(),
    precipMm: json["precip_mm"].toDouble(),
    precipIn: json["precip_in"].toDouble(),
    snowCm: json["snow_cm"].toDouble(),
    humidity: json["humidity"],
    cloud: json["cloud"],
    feelslikeC: json["feelslike_c"].toDouble(),
    feelslikeF: json["feelslike_f"].toDouble(),
    windchillC: json["windchill_c"].toDouble(),
    windchillF: json["windchill_f"].toDouble(),
    heatindexC: json["heatindex_c"].toDouble(),
    heatindexF: json["heatindex_f"].toDouble(),
    dewpointC: json["dewpoint_c"].toDouble(),
    dewpointF: json["dewpoint_f"].toDouble(),
    willItRain: json["will_it_rain"],
    chanceOfRain: json["chance_of_rain"],
    willItSnow: json["will_it_snow"],
    chanceOfSnow: json["chance_of_snow"],
    visKm: json["vis_km"].toDouble(),
    visMiles: json["vis_miles"].toDouble(),
    gustMph: json["gust_mph"].toDouble(),
    gustKph: json["gust_kph"].toDouble(),
    uv: json["uv"].toDouble(),
  );

  Map<String, dynamic> toMap() => {
    "time_epoch": timeEpoch,
    "time": time,
    "temp_c": tempC,
    "temp_f": tempF,
    "is_day": isDay,
    "condition": condition.toMap(),
    "wind_mph": windMph,
    "wind_kph": windKph,
    "wind_degree": windDegree,
    "wind_dir": windDir,
    "pressure_mb": pressureMb,
    "pressure_in": pressureIn,
    "precip_mm": precipMm,
    "precip_in": precipIn,
    "snow_cm": snowCm,
    "humidity": humidity,
    "cloud": cloud,
    "feelslike_c": feelslikeC,
    "feelslike_f": feelslikeF,
    "windchill_c": windchillC,
    "windchill_f": windchillF,
    "heatindex_c": heatindexC,
    "heatindex_f": heatindexF,
    "dewpoint_c": dewpointC,
    "dewpoint_f": dewpointF,
    "will_it_rain": willItRain,
    "chance_of_rain": chanceOfRain,
    "will_it_snow": willItSnow,
    "chance_of_snow": chanceOfSnow,
    "vis_km": visKm,
    "vis_miles": visMiles,
    "gust_mph": gustMph,
    "gust_kph": gustKph,
    "uv": uv,
  };
}

@HiveType(typeId: 10)
class Location {
  @HiveField(1)
  String name;
  @HiveField(2)
  String region;
  @HiveField(3)
  String country;
  @HiveField(4)
  double lat;
  @HiveField(5)
  double lon;
  @HiveField(6)
  String tzId;
  @HiveField(7)
  int localtimeEpoch;
  @HiveField(8)
  String localtime;

  Location({
    required this.name,
    required this.region,
    required this.country,
    required this.lat,
    required this.lon,
    required this.tzId,
    required this.localtimeEpoch,
    required this.localtime,
  });

  factory Location.fromJson(String str) => Location.fromMap(json.decode(str));

  String toJson() => json.encode(toMap());

  factory Location.fromMap(Map<String, dynamic> json) => Location(
    name: json["name"],
    region: json["region"],
    country: json["country"],
    lat: json["lat"].toDouble(),
    lon: json["lon"].toDouble(),
    tzId: json["tz_id"],
    localtimeEpoch: json["localtime_epoch"],
    localtime: json["localtime"],
  );

  Map<String, dynamic> toMap() => {
    "name": name,
    "region": region,
    "country": country,
    "lat": lat,
    "lon": lon,
    "tz_id": tzId,
    "localtime_epoch": localtimeEpoch,
    "localtime": localtime,
  };
}

class EnumValues<T> {
  Map<String, T> map;
  late Map<T, String> reverseMap;

  EnumValues(this.map);

  Map<T, String> get reverse {
    reverseMap = map.map((k, v) => MapEntry(v, k));
    return reverseMap;
  }
}
