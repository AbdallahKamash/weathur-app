import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weathur_app/state/cities_controller.dart';

City city(int id) =>
    City(id: id, name: 'City $id', region: 'R', country: 'C', lat: 1, lon: 2);

Future<CitiesController> load() async =>
    CitiesController(await SharedPreferences.getInstance());

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('adding a city makes it active', () async {
    final c = await load();
    expect(c.active, isNull);
    expect(c.add(city(1)), isTrue);
    expect(c.active!.key, 'id:1');
  });

  test('a saved city is selected, not added twice', () async {
    final c = await load();
    c..add(city(1))..add(city(2))..add(city(1));
    expect(c.cities, hasLength(2));
    expect(c.active!.key, 'id:1');
  });

  test('the 11th city is refused and current location does not count', () async {
    final c = await load();
    c.setHere(1, 2);
    for (var i = 1; i <= 10; i++) {
      expect(c.add(city(i)), isTrue);
    }
    expect(c.add(city(11)), isFalse);
    expect(c.active!.key, 'id:10');
    expect(c.cities, hasLength(11));
  });

  test('current location stays first', () async {
    final c = await load();
    c..add(city(1))..setHere(1, 2);
    expect(c.cities.first.isHere, isTrue);
    expect(c.active!.isHere, isTrue);
  });

  test('removing the active city moves to the next', () async {
    final c = await load();
    c..add(city(1))..add(city(2))..add(city(3))..select('id:2')..remove('id:2');
    expect(c.active!.key, 'id:3');
    c.remove('id:3');
    expect(c.active!.key, 'id:1');
    c.remove('id:1');
    expect(c.active, isNull);
  });

  test('undo puts a city back where it was', () async {
    final c = await load();
    c..add(city(1))..add(city(2))..add(city(3))..select('id:2')..remove('id:2')..undoRemove();
    expect(c.cities.map((x) => x.id), [1, 2, 3]);
    expect(c.active!.key, 'id:2');
  });

  test('reorder moves saved cities only', () async {
    final c = await load();
    c..setHere(1, 2)..add(city(1))..add(city(2))..add(city(3))..reorder('id:3', 0);
    expect(c.cities.map((x) => x.key), ['here', 'id:3', 'id:1', 'id:2']);
  });

  test('survives a reload', () async {
    final c = await load();
    c..setHere(3, 4, name: 'Home')..add(city(1))..add(city(2))..select('id:1');
    await c.saved;
    final again = await load();
    expect(again.cities.map((x) => x.key), ['here', 'id:1', 'id:2']);
    expect(again.active!.key, 'id:1');
    expect(again.cities.first.name, 'Home');
    expect(again.cities.first.lat, 3);
  });

  test('damaged saved cities start empty', () async {
    SharedPreferences.setMockInitialValues({'cities_v2': '{broken'});
    expect((await load()).cities, isEmpty);
  });
}
