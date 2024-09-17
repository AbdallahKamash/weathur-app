// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'forecast.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ForecastAdapter extends TypeAdapter<Forecast> {
  @override
  final int typeId = 1;

  @override
  Forecast read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Forecast(
      location: fields[1] as Location,
      current: fields[2] as Current,
      forecast: fields[3] as ForecastClass,
    );
  }

  @override
  void write(BinaryWriter writer, Forecast obj) {
    writer
      ..writeByte(3)
      ..writeByte(1)
      ..write(obj.location)
      ..writeByte(2)
      ..write(obj.current)
      ..writeByte(3)
      ..write(obj.forecast);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ForecastAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CurrentAdapter extends TypeAdapter<Current> {
  @override
  final int typeId = 2;

  @override
  Current read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Current(
      lastUpdatedEpoch: fields[1] as int,
      lastUpdated: fields[2] as String,
      tempC: fields[3] as double,
      tempF: fields[4] as double,
      isDay: fields[5] as int,
      condition: fields[6] as CurrentCondition,
      windMph: fields[7] as double,
      windKph: fields[8] as double,
      windDegree: fields[9] as int,
      windDir: fields[10] as String,
      pressureMb: fields[11] as double,
      pressureIn: fields[12] as double,
      precipMm: fields[13] as double,
      precipIn: fields[14] as double,
      humidity: fields[15] as int,
      cloud: fields[16] as int,
      feelslikeC: fields[17] as double,
      feelslikeF: fields[18] as double,
      windchillC: fields[19] as double,
      windchillF: fields[20] as double,
      heatindexC: fields[21] as double,
      heatindexF: fields[22] as double,
      dewpointC: fields[23] as double,
      dewpointF: fields[24] as double,
      visKm: fields[25] as double,
      visMiles: fields[26] as double,
      uv: fields[27] as double,
      gustMph: fields[28] as double,
      gustKph: fields[29] as double,
      airQuality: (fields[30] as Map).cast<String, double>(),
    );
  }

  @override
  void write(BinaryWriter writer, Current obj) {
    writer
      ..writeByte(30)
      ..writeByte(1)
      ..write(obj.lastUpdatedEpoch)
      ..writeByte(2)
      ..write(obj.lastUpdated)
      ..writeByte(3)
      ..write(obj.tempC)
      ..writeByte(4)
      ..write(obj.tempF)
      ..writeByte(5)
      ..write(obj.isDay)
      ..writeByte(6)
      ..write(obj.condition)
      ..writeByte(7)
      ..write(obj.windMph)
      ..writeByte(8)
      ..write(obj.windKph)
      ..writeByte(9)
      ..write(obj.windDegree)
      ..writeByte(10)
      ..write(obj.windDir)
      ..writeByte(11)
      ..write(obj.pressureMb)
      ..writeByte(12)
      ..write(obj.pressureIn)
      ..writeByte(13)
      ..write(obj.precipMm)
      ..writeByte(14)
      ..write(obj.precipIn)
      ..writeByte(15)
      ..write(obj.humidity)
      ..writeByte(16)
      ..write(obj.cloud)
      ..writeByte(17)
      ..write(obj.feelslikeC)
      ..writeByte(18)
      ..write(obj.feelslikeF)
      ..writeByte(19)
      ..write(obj.windchillC)
      ..writeByte(20)
      ..write(obj.windchillF)
      ..writeByte(21)
      ..write(obj.heatindexC)
      ..writeByte(22)
      ..write(obj.heatindexF)
      ..writeByte(23)
      ..write(obj.dewpointC)
      ..writeByte(24)
      ..write(obj.dewpointF)
      ..writeByte(25)
      ..write(obj.visKm)
      ..writeByte(26)
      ..write(obj.visMiles)
      ..writeByte(27)
      ..write(obj.uv)
      ..writeByte(28)
      ..write(obj.gustMph)
      ..writeByte(29)
      ..write(obj.gustKph)
      ..writeByte(30)
      ..write(obj.airQuality);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CurrentAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CurrentConditionAdapter extends TypeAdapter<CurrentCondition> {
  @override
  final int typeId = 3;

  @override
  CurrentCondition read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CurrentCondition(
      text: fields[1] as String,
      icon: fields[2] as String,
      code: fields[3] as int,
    );
  }

  @override
  void write(BinaryWriter writer, CurrentCondition obj) {
    writer
      ..writeByte(3)
      ..writeByte(1)
      ..write(obj.text)
      ..writeByte(2)
      ..write(obj.icon)
      ..writeByte(3)
      ..write(obj.code);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CurrentConditionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ForecastClassAdapter extends TypeAdapter<ForecastClass> {
  @override
  final int typeId = 4;

  @override
  ForecastClass read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ForecastClass(
      forecastday: (fields[1] as List).cast<Forecastday>(),
    );
  }

  @override
  void write(BinaryWriter writer, ForecastClass obj) {
    writer
      ..writeByte(1)
      ..writeByte(1)
      ..write(obj.forecastday);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ForecastClassAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ForecastdayAdapter extends TypeAdapter<Forecastday> {
  @override
  final int typeId = 5;

  @override
  Forecastday read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Forecastday(
      date: fields[1] as DateTime,
      dateEpoch: fields[2] as int,
      day: fields[3] as Day,
      astro: fields[4] as Astro,
      hour: (fields[5] as List).cast<Hour>(),
    );
  }

  @override
  void write(BinaryWriter writer, Forecastday obj) {
    writer
      ..writeByte(5)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.dateEpoch)
      ..writeByte(3)
      ..write(obj.day)
      ..writeByte(4)
      ..write(obj.astro)
      ..writeByte(5)
      ..write(obj.hour);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ForecastdayAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class AstroAdapter extends TypeAdapter<Astro> {
  @override
  final int typeId = 6;

  @override
  Astro read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Astro(
      sunrise: fields[1] as String,
      sunset: fields[2] as String,
      moonrise: fields[3] as String,
      moonset: fields[4] as String,
      moonPhase: fields[5] as String,
      moonIllumination: fields[6] as int,
      isMoonUp: fields[7] as int,
      isSunUp: fields[8] as int,
    );
  }

  @override
  void write(BinaryWriter writer, Astro obj) {
    writer
      ..writeByte(8)
      ..writeByte(1)
      ..write(obj.sunrise)
      ..writeByte(2)
      ..write(obj.sunset)
      ..writeByte(3)
      ..write(obj.moonrise)
      ..writeByte(4)
      ..write(obj.moonset)
      ..writeByte(5)
      ..write(obj.moonPhase)
      ..writeByte(6)
      ..write(obj.moonIllumination)
      ..writeByte(7)
      ..write(obj.isMoonUp)
      ..writeByte(8)
      ..write(obj.isSunUp);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AstroAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class DayAdapter extends TypeAdapter<Day> {
  @override
  final int typeId = 7;

  @override
  Day read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Day(
      maxtempC: fields[1] as double,
      maxtempF: fields[2] as double,
      mintempC: fields[3] as double,
      mintempF: fields[4] as double,
      avgtempC: fields[5] as double,
      avgtempF: fields[6] as double,
      maxwindMph: fields[7] as double,
      maxwindKph: fields[8] as double,
      totalprecipMm: fields[9] as double,
      totalprecipIn: fields[10] as double,
      totalsnowCm: fields[11] as double,
      avgvisKm: fields[12] as double,
      avgvisMiles: fields[13] as double,
      avghumidity: fields[14] as int,
      dailyWillItRain: fields[15] as int,
      dailyChanceOfRain: fields[16] as int,
      dailyWillItSnow: fields[17] as int,
      dailyChanceOfSnow: fields[18] as int,
      condition: fields[19] as DayCondition,
      uv: fields[20] as double,
    );
  }

  @override
  void write(BinaryWriter writer, Day obj) {
    writer
      ..writeByte(20)
      ..writeByte(1)
      ..write(obj.maxtempC)
      ..writeByte(2)
      ..write(obj.maxtempF)
      ..writeByte(3)
      ..write(obj.mintempC)
      ..writeByte(4)
      ..write(obj.mintempF)
      ..writeByte(5)
      ..write(obj.avgtempC)
      ..writeByte(6)
      ..write(obj.avgtempF)
      ..writeByte(7)
      ..write(obj.maxwindMph)
      ..writeByte(8)
      ..write(obj.maxwindKph)
      ..writeByte(9)
      ..write(obj.totalprecipMm)
      ..writeByte(10)
      ..write(obj.totalprecipIn)
      ..writeByte(11)
      ..write(obj.totalsnowCm)
      ..writeByte(12)
      ..write(obj.avgvisKm)
      ..writeByte(13)
      ..write(obj.avgvisMiles)
      ..writeByte(14)
      ..write(obj.avghumidity)
      ..writeByte(15)
      ..write(obj.dailyWillItRain)
      ..writeByte(16)
      ..write(obj.dailyChanceOfRain)
      ..writeByte(17)
      ..write(obj.dailyWillItSnow)
      ..writeByte(18)
      ..write(obj.dailyChanceOfSnow)
      ..writeByte(19)
      ..write(obj.condition)
      ..writeByte(20)
      ..write(obj.uv);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DayAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class DayConditionAdapter extends TypeAdapter<DayCondition> {
  @override
  final int typeId = 8;

  @override
  DayCondition read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DayCondition(
      text: fields[1] as String,
      icon: fields[2] as String,
      code: fields[3] as int,
    );
  }

  @override
  void write(BinaryWriter writer, DayCondition obj) {
    writer
      ..writeByte(3)
      ..writeByte(1)
      ..write(obj.text)
      ..writeByte(2)
      ..write(obj.icon)
      ..writeByte(3)
      ..write(obj.code);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DayConditionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class HourAdapter extends TypeAdapter<Hour> {
  @override
  final int typeId = 9;

  @override
  Hour read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Hour(
      timeEpoch: fields[1] as int,
      time: fields[2] as String,
      tempC: fields[3] as double,
      tempF: fields[4] as double,
      isDay: fields[5] as int,
      condition: fields[6] as DayCondition,
      windMph: fields[7] as double,
      windKph: fields[8] as double,
      windDegree: fields[9] as int,
      windDir: fields[10] as String,
      pressureMb: fields[11] as double,
      pressureIn: fields[12] as double,
      precipMm: fields[13] as double,
      precipIn: fields[14] as double,
      snowCm: fields[15] as double,
      humidity: fields[16] as int,
      cloud: fields[17] as int,
      feelslikeC: fields[18] as double,
      feelslikeF: fields[19] as double,
      windchillC: fields[20] as double,
      windchillF: fields[21] as double,
      heatindexC: fields[22] as double,
      heatindexF: fields[23] as double,
      dewpointC: fields[24] as double,
      dewpointF: fields[25] as double,
      willItRain: fields[26] as int,
      chanceOfRain: fields[27] as int,
      willItSnow: fields[28] as int,
      chanceOfSnow: fields[29] as int,
      visKm: fields[30] as double,
      visMiles: fields[31] as double,
      gustMph: fields[32] as double,
      gustKph: fields[33] as double,
      uv: fields[34] as double,
    );
  }

  @override
  void write(BinaryWriter writer, Hour obj) {
    writer
      ..writeByte(34)
      ..writeByte(1)
      ..write(obj.timeEpoch)
      ..writeByte(2)
      ..write(obj.time)
      ..writeByte(3)
      ..write(obj.tempC)
      ..writeByte(4)
      ..write(obj.tempF)
      ..writeByte(5)
      ..write(obj.isDay)
      ..writeByte(6)
      ..write(obj.condition)
      ..writeByte(7)
      ..write(obj.windMph)
      ..writeByte(8)
      ..write(obj.windKph)
      ..writeByte(9)
      ..write(obj.windDegree)
      ..writeByte(10)
      ..write(obj.windDir)
      ..writeByte(11)
      ..write(obj.pressureMb)
      ..writeByte(12)
      ..write(obj.pressureIn)
      ..writeByte(13)
      ..write(obj.precipMm)
      ..writeByte(14)
      ..write(obj.precipIn)
      ..writeByte(15)
      ..write(obj.snowCm)
      ..writeByte(16)
      ..write(obj.humidity)
      ..writeByte(17)
      ..write(obj.cloud)
      ..writeByte(18)
      ..write(obj.feelslikeC)
      ..writeByte(19)
      ..write(obj.feelslikeF)
      ..writeByte(20)
      ..write(obj.windchillC)
      ..writeByte(21)
      ..write(obj.windchillF)
      ..writeByte(22)
      ..write(obj.heatindexC)
      ..writeByte(23)
      ..write(obj.heatindexF)
      ..writeByte(24)
      ..write(obj.dewpointC)
      ..writeByte(25)
      ..write(obj.dewpointF)
      ..writeByte(26)
      ..write(obj.willItRain)
      ..writeByte(27)
      ..write(obj.chanceOfRain)
      ..writeByte(28)
      ..write(obj.willItSnow)
      ..writeByte(29)
      ..write(obj.chanceOfSnow)
      ..writeByte(30)
      ..write(obj.visKm)
      ..writeByte(31)
      ..write(obj.visMiles)
      ..writeByte(32)
      ..write(obj.gustMph)
      ..writeByte(33)
      ..write(obj.gustKph)
      ..writeByte(34)
      ..write(obj.uv);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HourAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class LocationAdapter extends TypeAdapter<Location> {
  @override
  final int typeId = 10;

  @override
  Location read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Location(
      name: fields[1] as String,
      region: fields[2] as String,
      country: fields[3] as String,
      lat: fields[4] as double,
      lon: fields[5] as double,
      tzId: fields[6] as String,
      localtimeEpoch: fields[7] as int,
      localtime: fields[8] as String,
    );
  }

  @override
  void write(BinaryWriter writer, Location obj) {
    writer
      ..writeByte(8)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.region)
      ..writeByte(3)
      ..write(obj.country)
      ..writeByte(4)
      ..write(obj.lat)
      ..writeByte(5)
      ..write(obj.lon)
      ..writeByte(6)
      ..write(obj.tzId)
      ..writeByte(7)
      ..write(obj.localtimeEpoch)
      ..writeByte(8)
      ..write(obj.localtime);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
