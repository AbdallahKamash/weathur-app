import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/location_source.dart';

import '../support/app_harness.dart';

http.Response places(List<(int, String, String)> found) => http.Response(
    jsonEncode([
      for (final (id, name, region) in found)
        {'id': id, 'name': name, 'region': region, 'country': 'Land', 'lat': 1, 'lon': 2},
    ]),
    200);

void main() {
  Future<TestApp> open(WidgetTester t,
      {Future<http.Response> Function(http.Request)? onRequest,
      int cities = 1,
      LocationStatus location = LocationStatus.denied,
      double text = 1}) async {
    final app = await TestApp.open(t,
        cities: [for (var i = 1; i <= cities; i++) testCity(i)],
        onRequest: onRequest,
        location: location,
        text: text);
    await t.tap(find.text('City 1'));
    await settle(t);
    return app;
  }

  Future<void> type(WidgetTester t, String text) async {
    await t.enterText(find.byType(TextField), text);
    await t.pump(const Duration(milliseconds: 310));
    await t.pump();
  }

  testWidgets('one letter does not search', (t) async {
    final app = await open(t, onRequest: (_) async => places([]));
    await type(t, 'L');
    expect(app.service.requests, isEmpty);
  });

  testWidgets('waits for a pause and sends one request', (t) async {
    final app = await open(t, onRequest: (_) async => places([]));
    for (final s in ['Lo', 'Lon', 'Lond']) {
      await t.enterText(find.byType(TextField), s);
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(app.service.requests, isEmpty);
    await t.pump(const Duration(milliseconds: 110));
    expect(app.service.requests.single.queryParameters['q'], 'Lond');
  });

  testWidgets('late results for older text are ignored', (t) async {
    final slow = Completer<http.Response>();
    await open(t,
        onRequest: (r) => r.url.queryParameters['q'] == 'Par'
            ? slow.future
            : Future.value(places([(2, 'Rome', 'Lazio')])));
    await type(t, 'Par');
    await type(t, 'Rom');
    expect(find.text('Rome'), findsOneWidget);
    slow.complete(places([(3, 'Paris', 'France')]));
    await t.pump();
    expect(find.text('Rome'), findsOneWidget);
    expect(find.text('Paris'), findsNothing);
  });

  testWidgets('results show region and country; choosing one opens it', (t) async {
    final app = await open(t,
        onRequest: (_) async => places([(7, 'Tripoli', 'Tarabulus')]));
    await type(t, 'Trip');
    expect(find.text('Tarabulus, Land'), findsOneWidget);
    await t.tap(find.text('Tripoli'));
    await settle(t);
    expect(find.byType(BottomSheet), findsNothing);
    expect(app.services.cities.active!.key, 'id:7');
    expect(find.text('Tripoli'), findsOneWidget);
  });

  testWidgets('says when nothing matches and when offline', (t) async {
    final app = await open(t, onRequest: (_) async => places([]));
    await type(t, 'Zzzz');
    expect(find.text('No places match "Zzzz".'), findsOneWidget);
    app.service.onRequest = (r) async => throw http.ClientException('x', r.url);
    await type(t, 'Zzzzz');
    expect(find.text("You're offline. Connect to search for a city."), findsOneWidget);
  });

  testWidgets('an 11th city is refused with the reason', (t) async {
    final app = await open(t,
        cities: 10, onRequest: (_) async => places([(99, 'Extra', '')]));
    await type(t, 'Extra');
    await t.tap(find.text('Extra').last);
    await settle(t);
    expect(find.textContaining('up to 10 cities'), findsOneWidget);
    expect(app.services.cities.cities, hasLength(10));
  });

  testWidgets('swipe removes, Undo restores', (t) async {
    final app = await open(t, cities: 2);
    await t.drag(find.text('City 2'), const Offset(-500, 0));
    await settle(t);
    await settle(t);
    expect(app.services.cities.cities, hasLength(1));
    await t.tap(find.text('Undo'));
    await settle(t);
    expect(app.services.cities.cities.map((c) => c.id), [1, 2]);
    expect(t.takeException(), isNull);
  });

  testWidgets('Edit removes and reorders without swiping', (t) async {
    final app = await open(t, cities: 3);
    await t.tap(find.text('Edit'));
    await settle(t);
    await t.tap(find.byTooltip('Move City 3 up'));
    await settle(t);
    expect(app.services.cities.cities.map((c) => c.id), [1, 3, 2]);
    await t.tap(find.byTooltip('Remove City 1'));
    await settle(t);
    expect(app.services.cities.cities.map((c) => c.id), [3, 2]);
  });

  testWidgets('dragging the handle reorders', (t) async {
    final app = await open(t, cities: 3);
    await t.tap(find.text('Edit'));
    await settle(t);
    final g = await t.startGesture(
        t.getCenter(find.byIcon(Icons.drag_handle_rounded).first));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(0, 9));
      await t.pump(const Duration(milliseconds: 50));
    }
    await g.up();
    await settle(t);
    expect(app.services.cities.cities.map((c) => c.id), [2, 1, 3]);
  });

  testWidgets('current location is added first', (t) async {
    final app = await open(t, location: LocationStatus.found);
    await t.tap(find.text('Use my location'));
    await settle(t);
    expect(app.services.cities.cities.first.isHere, isTrue);
    expect(app.services.cities.active!.isHere, isTrue);
  });

  testWidgets('refused location keeps search available', (t) async {
    await open(t);
    await t.tap(find.text('Use my location'));
    await settle(t);
    expect(find.text('Location is off. Choose a city instead.'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('removing the last city leads to the welcome page', (t) async {
    await open(t);
    await t.tap(find.text('Edit'));
    await settle(t);
    await t.tap(find.byTooltip('Remove City 1'));
    await settle(t);
    expect(find.byType(TextField), findsOneWidget);
    Navigator.of(t.element(find.byType(TextField))).pop();
    await settle(t);
    expect(find.text('Use my location'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('200% text does not overflow, editing or not', (t) async {
    await open(t, cities: 3, text: 2);
    expect(t.takeException(), isNull);
    await t.tap(find.text('Edit'));
    await settle(t);
    expect(t.takeException(), isNull);
  });
}
