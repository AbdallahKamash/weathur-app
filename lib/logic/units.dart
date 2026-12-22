/// Turns metric values into text in the chosen units.
class Units {
  const Units({
    this.fahrenheit = false,
    this.miles = false,
    this.inches = false,
  });

  factory Units.forRegion(String? countryCode) => Units(
        fahrenheit: _fahrenheit.contains(countryCode),
        miles: _american.contains(countryCode) || countryCode == 'GB',
        inches: _american.contains(countryCode),
      );

  static const _american = {'US', 'PR', 'GU', 'VI', 'AS', 'MP'};
  static const _fahrenheit = {
    ..._american,
    'BS',
    'BZ',
    'KY',
    'PW',
    'FM',
    'MH',
    'LR',
  };

  final bool fahrenheit, miles, inches;

  Units copyWith({bool? fahrenheit, bool? miles, bool? inches}) => Units(
        fahrenheit: fahrenheit ?? this.fahrenheit,
        miles: miles ?? this.miles,
        inches: inches ?? this.inches,
      );

  String temp(double? c) =>
      c == null ? '-' : '${(fahrenheit ? c * 9 / 5 + 32 : c).round()}°';

  String speed(double? kph) => kph == null
      ? '-'
      : miles
          ? '${(kph / 1.609344).round()} mph'
          : '${kph.round()} km/h';

  String distance(double? km) => km == null
      ? '-'
      : miles
          ? '${(km / 1.609344).round()} mi'
          : '${km.round()} km';

  String rain(double? mm) => mm == null
      ? '-'
      : inches
          ? '${(mm / 25.4).toStringAsFixed(2)} in'
          : '${mm.toStringAsFixed(1)} mm';

  String pressure(double? mb) => mb == null
      ? '-'
      : inches
          ? '${(mb * 0.02953).toStringAsFixed(1)} in'
          : '${mb.round()} mb';

  @override
  bool operator ==(Object other) =>
      other is Units &&
      other.fahrenheit == fahrenheit &&
      other.miles == miles &&
      other.inches == inches;

  @override
  int get hashCode => Object.hash(fahrenheit, miles, inches);
}
