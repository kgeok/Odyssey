import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_webservice/places.dart' as places;
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:odyssey/auth.dart';
import 'package:odyssey/data_management.dart';
import 'package:odyssey/dialogs.dart';
import 'package:odyssey/main.dart';
import 'package:odyssey/theme/custom_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    databaseFactory = databaseFactorySqflitePlugin;

    // Mock platform channels for sqflite and url_launcher so widget interactions don't fail
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.tekartik.sqflite'),
      (MethodCall methodCall) async {
        if (methodCall.method == 'getDatabasesPath') {
          return '/mock/databases';
        }
        if (methodCall.method == 'openDatabase') {
          return 1;
        }
        if (methodCall.method == 'query' || methodCall.method == 'rawQuery') {
          return <Map<String, dynamic>>[];
        }
        return 0;
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (MethodCall methodCall) async => true,
    );
  });

  // Initialize global variables to a known clean state before each test
  setUp(() {
    pincolor = Color(int.parse(defaultPinColor));
    colorBuffer = defaultPinColor.substring(2);
    pickerColor = const Color(0xffff0000);
    currentColor = const Color(0xffff0000);
    center = LatLng(defaultCenterLat, defaultCenterLng);
    currentLocation = center;
    mapType = defaultMapType;
    pinshape = defaultPinShape;
    shape = defaultPinShape;
    bearing = defaultBearing;
    mapZoom = defaultMapZoom;
    pinCounter = 0;
    waypointCounter = 0;
    caption = "";
    captionBuffer = "";
    note = "";
    noteBuffer = "";
    locationBuffer = "";
    addressBuffer = "";
    catselection = null;
    svgString = "";
    onboarding = 0;
    camFlashlight = false;
    camAutozoom = false;
    pins.clear();
    waypoints.clear();
    journal.clear();
    nearbyresults.clear();
    statemarkers.clear();
    statepolylines.clear();
    statecircles.clear();
    date = DateTime.now().toString().substring(0, 10);
    filter = "";
  });

  group('PinData Model', () {
    test('PinData constructor initializes properties correctly', () {
      final now = DateTime.now().toString().substring(0, 10);
      final photoBytes = Uint8List.fromList([1, 2, 3, 4]);
      final pin = PinData(
        pinid: 1,
        pinwaypoint: 5,
        pincaption: 'Test Caption',
        pindate: now,
        pinnote: 'Test Note',
        pinphoto: photoBytes,
        pinshape: 'square',
        pincolor: Colors.red,
        pincoor: const LatLng(10, 20),
        pinlocation: 'Test Location',
      );

      expect(pin.pinid, 1);
      expect(pin.pinwaypoint, 5);
      expect(pin.pincaption, 'Test Caption');
      expect(pin.pindate, now);
      expect(pin.pinnote, 'Test Note');
      expect(pin.pinphoto, photoBytes);
      expect(pin.pinshape, 'square');
      expect(pin.pincolor, Colors.red);
      expect(pin.pincoor, const LatLng(10, 20));
      expect(pin.pinlocation, 'Test Location');
    });

    test('PinData copyWith updates specific fields and preserves others', () {
      final original = PinData(
        pinid: 1,
        pinwaypoint: 2,
        pincaption: 'Old Caption',
        pindate: '2023-01-01',
        pinnote: 'Old Note',
        pinshape: 'circle',
        pincolor: Colors.blue,
        pincoor: const LatLng(12.34, 56.78),
        pinlocation: 'Old Location',
      );

      final updated = original.copyWith(
        pincaption: 'New Caption',
        pinnote: 'New Note',
        pinshape: 'star',
        pincolor: Colors.green,
      );

      expect(updated.pinid, 1);
      expect(updated.pinwaypoint, 2);
      expect(updated.pincaption, 'New Caption');
      expect(updated.pindate, '2023-01-01');
      expect(updated.pinnote, 'New Note');
      expect(updated.pinshape, 'star');
      expect(updated.pincolor, Colors.green);
      expect(updated.pincoor, const LatLng(12.34, 56.78));
      expect(updated.pinlocation, 'Old Location');

      // Original remains untouched
      expect(original.pincaption, 'Old Caption');
      expect(original.pinshape, 'circle');
      expect(original.pincolor, Colors.blue);
    });

    test('PinData copyWith with no arguments preserves all properties', () {
      final pin = PinData(
        pinid: 3,
        pincaption: 'Caption',
        pindate: '2023-05-01',
        pinnote: 'Note',
        pinshape: 'diamond',
        pincolor: Colors.yellow,
        pincoor: const LatLng(1, 2),
        pinlocation: 'Location',
      );

      final clone = pin.copyWith();
      expect(clone.pinid, pin.pinid);
      expect(clone.pinwaypoint, pin.pinwaypoint);
      expect(clone.pincaption, pin.pincaption);
      expect(clone.pindate, pin.pindate);
      expect(clone.pinnote, pin.pinnote);
      expect(clone.pinshape, pin.pinshape);
      expect(clone.pincolor, pin.pincolor);
      expect(clone.pincoor, pin.pincoor);
      expect(clone.pinlocation, pin.pinlocation);
      expect(clone.pinphoto, pin.pinphoto);
    });
  });

  group('NearByData Model', () {
    test('NearByData constructor initializes properties correctly', () {
      final nearby = NearByData(
        id: 1,
        name: 'Test Place',
        rating: 4.5,
        coor: const LatLng(10, 20),
        distance: [5.0, 3.1],
        category: 'Restaurant',
        note: 'Good food',
        photoRef: 'photo_ref_123',
        price: 'Moderate',
        state: true,
      );

      expect(nearby.id, 1);
      expect(nearby.name, 'Test Place');
      expect(nearby.rating, 4.5);
      expect(nearby.coor, const LatLng(10, 20));
      expect(nearby.distance, [5.0, 3.1]);
      expect(nearby.category, 'Restaurant');
      expect(nearby.note, 'Good food');
      expect(nearby.photoRef, 'photo_ref_123');
      expect(nearby.price, 'Moderate');
      expect(nearby.state, isTrue);
    });

    test('NearByData handles optional nullable fields', () {
      final nearby = NearByData(
        id: 2,
        name: 'Simple Park',
        rating: 4.0,
        coor: const LatLng(0, 0),
        distance: [1.0, 0.62],
        category: 'Park',
        state: false,
      );

      expect(nearby.note, isNull);
      expect(nearby.photoRef, isNull);
      expect(nearby.price, isNull);
      expect(nearby.state, isFalse);
    });
  });

  group('Data Management & Conversions', () {
    test('colorToString converts Color to 0x prefixed hex string', () {
      expect(colorToString(const Color(0xFFFF0000)), '0xffff0000');
      expect(colorToString(const Color(0xFF00FF00)), '0xff00ff00');
      expect(colorToString(const Color(0xFF0000FF)), '0xff0000ff');
      expect(colorToString(const Color(0x80123456)), '0x80123456');
    });

    test('locationToString converts LatLng to clean string', () {
      expect(locationToString(const LatLng(34.052235, -118.243683)),
          '34.052235, -118.243683');
      expect(locationToString(const LatLng(0.0, 0.0)), '0.0, 0.0');
    });

    test('stringToLocation converts valid string to LatLng', () {
      final result1 = stringToLocation('34.052235, -118.243683');
      expect(result1.latitude, 34.052235);
      expect(result1.longitude, -118.243683);

      final result2 = stringToLocation('(40.7128, -74.0060)');
      expect(result2.latitude, 40.7128);
      expect(result2.longitude, -74.0060);

      final result3 = stringToLocation('  51.5074 , -0.1278  ');
      expect(result3.latitude, 51.5074);
      expect(result3.longitude, -0.1278);
    });

    test('stringToLocation handles invalid string gracefully with fallback',
        () {
      expect(stringToLocation('invalid_coords'), const LatLng(640, 640));
      expect(stringToLocation(''), const LatLng(640, 640));
      expect(stringToLocation('not,coords'), const LatLng(640, 640));
    });

    test('stringToMapType converts string to MapType', () {
      expect(stringToMapType('MapType.normal'), MapType.normal);
      expect(stringToMapType('MapType.hybrid'), MapType.hybrid);
      expect(stringToMapType('MapType.terrain'), MapType.terrain);
      expect(stringToMapType('MapType.satellite'), MapType.satellite);
      expect(stringToMapType('unknown_type'), MapType.normal);
    });

    test(
        'mapTypeToString returns human readable representation of global mapType',
        () {
      mapType = MapType.normal;
      expect(mapTypeToString(mapType), 'Standard');

      mapType = MapType.hybrid;
      expect(mapTypeToString(mapType), 'Hybrid');

      mapType = MapType.terrain;
      expect(mapTypeToString(mapType), 'Terrain');

      mapType = MapType.satellite;
      expect(mapTypeToString(mapType), 'Satellite');
    });

    test('hexColorRegexFull validates 8-digit hex strings', () {
      expect(hexColorRegexFull.hasMatch('0xff000000'), isTrue);
      expect(hexColorRegexFull.hasMatch('0xFFFFFFFF'), isTrue);
      expect(hexColorRegexFull.hasMatch('0xff123456'), isTrue);
      expect(hexColorRegexFull.hasMatch('#ffffff'), isFalse);
      expect(hexColorRegexFull.hasMatch('0x000000'), isFalse);
      expect(hexColorRegexFull.hasMatch('0xffzzzzzz'), isFalse);
    });

    test('hexColorRegexWeb validates 6-digit hex strings', () {
      expect(hexColorRegexWeb.hasMatch('#ffffff'), isTrue);
      expect(hexColorRegexWeb.hasMatch('#000000'), isTrue);
      expect(hexColorRegexWeb.hasMatch('ffffff'), isTrue);
      expect(hexColorRegexWeb.hasMatch('123456'), isTrue);
      expect(hexColorRegexWeb.hasMatch('#FFF'), isFalse);
      expect(hexColorRegexWeb.hasMatch('#ffffffff'), isFalse);
      expect(hexColorRegexWeb.hasMatch('xyz123'), isFalse);
    });
  });

  group('Main Utility Functions', () {
    test('shapeHandler returns correct SVG and updates pinshape for all shapes',
        () {
      colorBuffer = "FF0000";

      final circleSvg = shapeHandler("circle");
      expect(circleSvg, contains('M8 35.6558C8'));
      expect(circleSvg, contains('fill="#FF0000"'));
      expect(pinshape, "circle");

      final squareSvg = shapeHandler("square");
      expect(squareSvg, contains('M8 6L68 6L68 66L8 66L8 6Z'));
      expect(squareSvg, contains('fill="#FF0000"'));
      expect(pinshape, "square");

      final diamondSvg = shapeHandler("diamond");
      expect(diamondSvg, contains('M38 6L68 36L38 66L8 36L38 6Z'));
      expect(diamondSvg, contains('fill="#FF0000"'));
      expect(pinshape, "diamond");

      final starSvg = shapeHandler("star");
      expect(starSvg, contains('M38 3L47.2705'));
      expect(starSvg, contains('fill="#FF0000"'));
      expect(pinshape, "star");

      final heartSvg = shapeHandler("heart");
      expect(heartSvg, contains('M23.8309 7.0076C22.9785'));
      expect(heartSvg, contains('fill="#FF0000"'));
      expect(pinshape, "heart");

      final defaultSvg = shapeHandler("unknown_shape");
      expect(defaultSvg, contains('M8 35.6558C8'));
      expect(pinshape, "unknown_shape");
    });

    test('colorToHex converts Color to correct hex string', () {
      colorToHex(const Color(0xFF2196F3));
      expect(colorBuffer, "2196f3");

      colorToHex(const Color(0xFFFF0000));
      expect(colorBuffer, "ff0000");

      colorToHex(const Color(0xFF00FF00));
      expect(colorBuffer, "00ff00");
    });

    test('priceToString maps places.PriceLevel correctly', () {
      expect(priceToString(places.PriceLevel.free), "Free");
      expect(priceToString(places.PriceLevel.inexpensive), "Inexpensive");
      expect(priceToString(places.PriceLevel.moderate), "Moderate");
      expect(priceToString(places.PriceLevel.expensive), "Expensive");
      expect(priceToString(places.PriceLevel.veryExpensive), "Very Expensive");
      expect(priceToString(null), "N/A");
    });

    test('latLngDifferenceToKmMiles computes distances correctly', () {
      // Null inputs
      expect(latLngDifferenceToKmMiles(inputOne: null, inputTwo: null), [0, 0]);
      expect(
          latLngDifferenceToKmMiles(
              inputOne: const LatLng(10, 20), inputTwo: null),
          [0, 0]);
      expect(
          latLngDifferenceToKmMiles(
              inputOne: null, inputTwo: const LatLng(10, 20)),
          [0, 0]);

      // Identical coordinates
      expect(
          latLngDifferenceToKmMiles(
              inputOne: const LatLng(40.7128, -74.0060),
              inputTwo: const LatLng(40.7128, -74.0060)),
          [0.0, 0.0]);

      // Distance between NYC and Philadelphia
      final diff = latLngDifferenceToKmMiles(
          inputOne: const LatLng(40.7128, -74.0060),
          inputTwo: const LatLng(39.9526, -75.1652));
      expect(diff[0], greaterThan(120.0));
      expect(diff[0], lessThan(150.0));
      expect(diff[1], greaterThan(70.0));
      expect(diff[1], lessThan(95.0));
    });

    test('deletePolyline removes polyline with given ID', () {
      statepolylines = {
        const Polyline(polylineId: PolylineId('1')),
        const Polyline(polylineId: PolylineId('2')),
      };

      deletePolyline(1);
      expect(statepolylines.any((p) => p.polylineId == const PolylineId('1')),
          isFalse);
      expect(statepolylines.any((p) => p.polylineId == const PolylineId('2')),
          isTrue);
    });

    test('deleteCircle removes circle with given ID', () {
      statecircles = {
        const Circle(circleId: CircleId('10')),
        const Circle(circleId: CircleId('20')),
      };

      deleteCircle(10);
      expect(
          statecircles.any((c) => c.circleId == const CircleId('10')), isFalse);
      expect(
          statecircles.any((c) => c.circleId == const CircleId('20')), isTrue);
    });

    test('cleanBuffers resets global caption and note buffers', () {
      caption = "old_caption";
      captionBuffer = "old_caption_buffer";
      note = "old_note";
      noteBuffer = "old_note_buffer";
      locationBuffer = "old_location_buffer";
      addressBuffer = "old_address_buffer";

      cleanBuffers();

      expect(caption, "");
      expect(captionBuffer, "");
      expect(note, "");
      expect(noteBuffer, "");
      expect(locationBuffer, "");
      expect(addressBuffer, "");
    });

    test('routeColors contains valid palette mapped 0 to 8', () {
      expect(routeColors.length, 9);
      for (int i = 0; i <= 8; i++) {
        expect(routeColors.containsKey(i), isTrue);
      }
      expect(routeColors[0], 0xFFE91E63);
      expect(routeColors[8], 0xFF000000);
    });
  });

  group('CustomTheme Configuration', () {
    test('CustomTheme lightTheme and darkTheme define expected styles', () {
      final light = CustomTheme.lightTheme;
      expect(light.useMaterial3, isTrue);
      expect(light.primaryColor, lightMode);
      expect(light.dividerColor, darkMode);

      final dark = CustomTheme.darkTheme;
      expect(dark.useMaterial3, isTrue);
      expect(dark.primaryColor, darkMode);
      expect(dark.dividerColor, lightMode);
    });
  });

  group('Dialog Widgets', () {
    testWidgets('simpleDialog renders warning dialog with Cancel and OK',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => simpleDialog(context, 'Warning Title',
                    'Body line 1', 'Body line 2', 'warning'),
                child: const Text('Open Warning'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Warning'));
      await tester.pumpAndSettle();

      expect(find.text('Warning Title'), findsOneWidget);
      expect(find.text('Body line 1'), findsOneWidget);
      expect(find.text('Body line 2'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('OK'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Warning Title'), findsNothing);
    });

    testWidgets('simpleDialog renders error dialog with Dismiss button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => simpleDialog(context, 'Error Occurred',
                    'Error Detail 1', 'Error Detail 2', 'error'),
                child: const Text('Open Error'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Error'));
      await tester.pumpAndSettle();

      expect(find.text('Error Occurred'), findsOneWidget);
      expect(find.text('Error Detail 1'), findsOneWidget);
      expect(find.text('Dismiss'), findsOneWidget);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      expect(find.text('Error Occurred'), findsNothing);
    });

    testWidgets('simpleDialog renders info dialog with OK button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => simpleDialog(context, 'Info Title',
                    'Info Line 1', 'Info Line 2', 'info'),
                child: const Text('Open Info'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Info'));
      await tester.pumpAndSettle();

      expect(find.text('Info Title'), findsOneWidget);
      expect(find.text('OK'), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Info Title'), findsNothing);
    });

    testWidgets('complexDialog renders all 4 body sections',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => complexDialog(context, 'Complex Title',
                    'Section 1', 'Section 2', 'Section 3', 'Section 4', 'info'),
                child: const Text('Open Complex'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Complex'));
      await tester.pumpAndSettle();

      expect(find.text('Complex Title'), findsOneWidget);
      expect(find.text('Section 1'), findsOneWidget);
      expect(find.text('Section 2'), findsOneWidget);
      expect(find.text('Section 3'), findsOneWidget);
      expect(find.text('Section 4'), findsOneWidget);
      expect(find.text('OK'), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Complex Title'), findsNothing);
    });

    testWidgets('aboutDialog displays application info and dismisses',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => aboutDialog(context),
                child: const Text('Open About'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open About'));
      await tester.pumpAndSettle();

      expect(find.text('Odyssey'), findsOneWidget);
      expect(find.text('Acknowledgements'), findsOneWidget);
      expect(find.text('Dismiss'), findsOneWidget);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      expect(find.text('Dismiss'), findsNothing);
    });

    testWidgets('helpDialog displays quick start guide and dismisses',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => helpDialog(context),
                child: const Text('Open Help'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Help'));
      await tester.pumpAndSettle();

      expect(find.text('Quick Start'), findsOneWidget);
      expect(find.text('Tap anywhere on the map to set a Pin'), findsOneWidget);
      expect(find.text('Dismiss'), findsOneWidget);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      expect(find.text('Quick Start'), findsNothing);
    });

    testWidgets(
        'onboardDialog displays welcome modal bottom sheet and dismisses',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => onboardDialog(context),
                child: const Text('Open Onboard'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Onboard'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Odyssey'), findsOneWidget);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await tester.pumpAndSettle();

      final getStartedFinder = find.text('Get Started');
      expect(getStartedFinder, findsOneWidget);

      await tester.tap(getStartedFinder);
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Odyssey'), findsNothing);
    });

    testWidgets(
        'shapeDialog displays shape options and updates shape variable on select',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => shapeDialog(context),
                child: const Text('Open Shapes'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Shapes'));
      await tester.pumpAndSettle();

      expect(find.text('Pin Shape'), findsOneWidget);
      expect(find.text('Circle'), findsOneWidget);
      expect(find.text('Square'), findsOneWidget);
      expect(find.text('Diamond'), findsOneWidget);
      expect(find.text('Star'), findsOneWidget);
      expect(find.text('Heart'), findsOneWidget);

      await tester.tap(find.text('Heart'));
      await tester.pumpAndSettle();

      expect(shape, 'heart');
      expect(find.text('Pin Shape'), findsNothing);
    });
  });

  group('SettingsPage Widget', () {
    testWidgets('SettingsPage renders main layout, cards, and list tiles',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text(sku), findsOneWidget);
      expect(find.text('Acknowledgements'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Quick Start'), findsOneWidget);
      expect(find.text('Toggle Map View'), findsOneWidget);
      expect(find.text('Toggle Map Details'), findsOneWidget);
    });

    testWidgets('SettingsPage Clear All Pins warning dialog opens and cancels',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      final clearPinsTile = find.text('Clear All Pins');
      await tester.scrollUntilVisible(clearPinsTile, 100.0);
      await tester.tap(clearPinsTile);
      await tester.pumpAndSettle();

      expect(find.text('Clear All Pins?'), findsOneWidget);
      expect(find.text('This Will Also Clear The Journal And Waypoints'),
          findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Clear All Pins?'), findsNothing);
    });

    testWidgets(
        'SettingsPage Clear All Pin Photos warning dialog opens and cancels',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      final clearPhotosTile = find.text('Clear All Pin Photos');
      await tester.scrollUntilVisible(clearPhotosTile, 100.0);
      await tester.tap(clearPhotosTile);
      await tester.pumpAndSettle();

      expect(find.text('Clear All Photos?'), findsOneWidget);
      expect(find.text('Are You Sure You Want To Clear All Photos From Pins?'),
          findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Clear All Photos?'), findsNothing);
    });

    testWidgets(
        'SettingsPage Manage Waypoints shows No Waypoints dialog when waypoints empty',
        (WidgetTester tester) async {
      waypoints.clear();

      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      final manageWaypointsTile = find.text('Manage Waypoints');
      await tester.scrollUntilVisible(manageWaypointsTile, 100.0);
      await tester.tap(manageWaypointsTile);
      await tester.pumpAndSettle();

      expect(find.text('No Waypoints'), findsOneWidget);
      expect(find.text('Add A Waypoint First To Manage Waypoints.'),
          findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('No Waypoints'), findsNothing);
    });

    testWidgets(
        'SettingsPage Copy Journal Contents copies formatted text to clipboard',
        (WidgetTester tester) async {
      String? capturedClipboardText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            capturedClipboardText = methodCall.arguments['text'] as String?;
          }
          return null;
        },
      );

      pins.add(PinData(
        pinid: 0,
        pincaption: 'Eiffel Tower',
        pindate: '2023-06-15',
        pinnote: 'Lovely view',
        pinshape: 'circle',
        pincolor: Colors.red,
        pincoor: const LatLng(48.8584, 2.2945),
        pinlocation: 'Paris, France',
      ));

      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: scaffoldMessengerKey,
          home: const SettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      final copyTile = find.text('Copy Journal Contents');
      await tester.scrollUntilVisible(copyTile, 100.0);
      await tester.tap(copyTile);
      await tester.pump();

      expect(capturedClipboardText, contains('Eiffel Tower'));
      expect(capturedClipboardText, contains('Paris, France'));
      expect(capturedClipboardText, contains('Lovely view'));
      expect(capturedClipboardText, contains('CIRCLE'));
    });

    testWidgets('SettingsPage Import Journal Contents dialog opens and cancels',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      final importTile = find.text('Import Journal Contents');
      await tester.scrollUntilVisible(importTile, 100.0);
      await tester.tap(importTile);
      await tester.pumpAndSettle();

      expect(find.text('Import Journal Content'), findsOneWidget);
      expect(find.text('Import Each Entry As A New Line'), findsOneWidget);
      expect(
          find.text('Color HEX Must Be 6-digit Alphanumeric'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Import Journal Content'), findsNothing);
    });

    testWidgets(
        'SettingsPage Manage Waypoints displays waypoint list when waypoints exist',
        (WidgetTester tester) async {
      waypoints[1] = const LatLng(10, 20);
      pins.add(PinData(
        pinid: 0,
        pinwaypoint: 1,
        pincaption: 'Waypoint Pin',
        pindate: '2023-01-01',
        pinnote: '',
        pinshape: 'circle',
        pincolor: Colors.red,
        pincoor: const LatLng(10, 20),
        pinlocation: 'Point A Location',
      ));

      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      final manageWaypointsTile = find.text('Manage Waypoints');
      await tester.scrollUntilVisible(manageWaypointsTile, 100.0);
      await tester.tap(manageWaypointsTile);
      await tester.pumpAndSettle();

      expect(find.text('Manage Wayponts'), findsOneWidget);
      expect(find.text('Waypoint - Point 1'), findsOneWidget);
      expect(find.text('Point A Location'), findsOneWidget);
      expect(find.text('Delete All'), findsOneWidget);
      expect(find.text('Dismiss'), findsOneWidget);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      expect(find.text('Manage Wayponts'), findsNothing);
    });

    testWidgets('SettingsPage Toggle Map View cycles through mapType',
        (WidgetTester tester) async {
      mapType = MapType.normal;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              ),
              child: const Text('Open Settings'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();

      final toggleMapViewTile = find.text('Toggle Map View');
      await tester.scrollUntilVisible(toggleMapViewTile, 100.0);
      await tester.tap(toggleMapViewTile);
      await tester.pumpAndSettle();

      expect(mapType, MapType.hybrid);
    });

    testWidgets('SettingsPage Toggle Map Details cycles map mode',
        (WidgetTester tester) async {
      mapType = MapType.normal;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              ),
              child: const Text('Open Settings'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();

      final toggleMapDetailsTile = find.text('Toggle Map Details');
      await tester.scrollUntilVisible(toggleMapDetailsTile, 100.0);
      await tester.tap(toggleMapDetailsTile);
      await tester.pumpAndSettle();

      expect(mapType, MapType.terrain);
    });
  });

  group('DebugPage Widget', () {
    testWidgets('DebugPage renders and opens Current API Keys dialog',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: DebugPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('View Current API Keys'), findsOneWidget);
      expect(find.text('Test Function'), findsOneWidget);

      await tester.tap(find.text('View Current API Keys'));
      await tester.pumpAndSettle();

      expect(find.text('Current API Keys'), findsOneWidget);
      expect(find.text('Google Maps Key: $apikey \n'), findsOneWidget);
      expect(find.text('OK'), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Current API Keys'), findsNothing);
    });
  });

  group('Extended Geometry, State, and Theme Verification', () {
    test('latLngDifferenceToKmMiles returns 0 for identical coordinates', () {
      final pos = LatLng(37.7749, -122.4194);
      final dist = latLngDifferenceToKmMiles(inputOne: pos, inputTwo: pos);
      expect(dist[0], equals(0.0));
      expect(dist[1], equals(0.0));
    });

    test('latLngDifferenceToKmMiles calculates cross-equator distances', () {
      final sydney = LatLng(-33.8688, 151.2093);
      final london = LatLng(51.5074, -0.1278);
      final dist =
          latLngDifferenceToKmMiles(inputOne: sydney, inputTwo: london);
      expect(dist[0], greaterThan(16000));
      expect(dist[0], lessThan(18000));
      expect(dist[1], closeTo(dist[0] * 0.621371, 1.0));
    });

    test('cleanBuffers clears all active string and location buffers', () {
      caption = "Test Caption";
      captionBuffer = "Test Buffer";
      note = "Test Note";
      noteBuffer = "Note Buffer";
      addressBuffer = "123 Main St";
      locationBuffer = "37.77, -122.41";

      cleanBuffers();

      expect(caption, isEmpty);
      expect(captionBuffer, isEmpty);
      expect(note, isEmpty);
      expect(noteBuffer, isEmpty);
      expect(addressBuffer, isEmpty);
      expect(locationBuffer, isEmpty);
    });

    test(
        'CustomTheme defines consistent theme properties across light and dark modes',
        () {
      final light = CustomTheme.lightTheme;
      final dark = CustomTheme.darkTheme;

      expect(light.useMaterial3, isTrue);
      expect(dark.useMaterial3, isTrue);
      expect(light.primaryColor, equals(lightMode));
      expect(dark.primaryColor, equals(darkMode));
      expect(light.dialogTheme.backgroundColor, equals(lightMode));
      expect(dark.dialogTheme.backgroundColor, equals(darkMode));
    });

    testWidgets('complexDialog renders info dialog and dismisses cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => complexDialog(
                  context,
                  'Info Dialog',
                  'Section A',
                  'Section B',
                  'Section C',
                  'Section D',
                  'info',
                ),
                child: const Text('Open Complex Info'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Complex Info'));
      await tester.pumpAndSettle();

      expect(find.text('Info Dialog'), findsOneWidget);
      expect(find.text('Section A'), findsOneWidget);
      expect(find.text('Section B'), findsOneWidget);
      expect(find.text('Section C'), findsOneWidget);
      expect(find.text('Section D'), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Info Dialog'), findsNothing);
    });
  });
}
