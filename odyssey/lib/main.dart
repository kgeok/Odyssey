// ignore_for_file: avoid_print
import 'dart:collection';
import 'dart:math';
import 'dart:ui' as ui;
import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:odyssey/dialogs.dart';
import 'package:odyssey/theme/custom_theme.dart';
import 'package:odyssey/data_management.dart';
import 'package:odyssey/auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:location/location.dart' as prefix;
import 'package:geocoding/geocoding.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:google_maps_webservice/places.dart' as places;
import 'package:mobile_scanner/mobile_scanner.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
  ));
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: CustomTheme.lightTheme,
    darkTheme: CustomTheme.darkTheme,
    initialRoute: '/',
    routes: {
      '/': (context) => const OdysseyMain(),
      '/settings': (context) => const SettingsPage(),
    },
  ));
}

class OdysseyMain extends StatefulWidget {
  const OdysseyMain({super.key});
  @override
  OdysseyMainState createState() => OdysseyMainState();

  //Debug
  static const OdysseyMain instance = OdysseyMain._init();
  const OdysseyMain._init();
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => SettingsPageState();
}

GlobalKey<OdysseyMainState> key = GlobalKey();
//Variables that we will be using, will try to minimize in the future
const String sku = "Odyssey";
const String version = "1.5.1";
const String release = "Pre-Release";
const debug = false;
late GoogleMapController mapController;
Color pincolor = Color(int.parse(defaultPinColor));
String colorBuffer =
    "FF0000"; //Default Pin Color when Map settings are not initialized
Color pickerColor = Color(int.parse(
    defaultPinColor)); //Value is not constant because it is changed with the picker
Color currentColor = Color(int.parse(
    defaultPinColor)); //Value is not constant because it is changed with the picker
LatLng center =
    LatLng(defaultCenterLat, defaultCenterLng); //Default center of Map
LatLng currentLocation = center; //Using center as a buffer
MapType mapType = defaultMapType; //Default Map Type
String pinshape = defaultPinShape; //Default Pin shape
double bearing = defaultBearing; //Rotation of Map
double mapZoom = defaultMapZoom; //Zoom of Map
String shape =
    defaultPinShape; //This variable is used to the BitMapDescriptor exclusively
int pinCounter = 0;
int waypointCounter = 0;
String caption = ""; //Null if not initilized
String captionBuffer =
    ""; //Temp Buffer for the Caption before it goes into PinData
String note = "";
String noteBuffer = ""; //Temp Buffer for the Note before it goes into PinData
String locationBuffer =
    ""; //Temp Buffer for the results for reverseGeocoder before it goes into PinData
String addressBuffer =
    ""; //Temp Buffer for Pin From Address before it goes into geocoder
int? catselection; //Category Selection for NearBy
String svgString =
    ""; //We're just leaving this blank to init it, shapeHandler will return the real value
int onboarding = 0;
List<PinData> pins =
    []; //Pins is a seperate list from statemarkers, independent from whats used by GMapsController
SplayTreeMap<int, LatLng> waypoints = SplayTreeMap<int,
    LatLng>(); //Need a SplayTreeMap Object to keep track of IDs and LatLngs
List<int> journal = [];
List<NearByData> nearbyresults = [];
Set<Marker> statemarkers = {};
Set<Polyline> statepolylines = {};
Set<Circle> statecircles = {};
final photo = ImagePicker();
DateTime currentDate = DateTime.now();
String date = currentDate.toString().substring(0, 10);
String filter = "";
bool camFlashlight = false; //Flashlight for Scan QR Code
bool camAutozoom = false;

//Only using for Main State Scaffold, Main State has it's own Global Key
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class PinData {
  int pinid;
  int? pinwaypoint;
  late String? pincaption = "";
  late String? pindate;
  late Color pincolor = Color(int.parse(defaultPinColor));
  late LatLng pincoor;
  late String pinlocation = "";
  late String? pinnote = "";
  late String pinshape = defaultPinShape;
  late Uint8List? pinphoto;

  PinData(
      {required this.pinid,
      this.pinwaypoint,
      required this.pincaption,
      required this.pindate,
      required this.pinnote,
      this.pinphoto,
      required this.pinshape,
      required this.pincolor,
      required this.pincoor,
      required this.pinlocation});

  PinData copyWith({
    int? pinid,
    int? pinwaypoint,
    String? pincaption,
    String? pindate,
    Color? pincolor,
    LatLng? pincoor,
    String? pinlocation,
    String? pinnote,
    String? pinshape,
    Uint8List? pinphoto,
  }) {
    return PinData(
      pinid: pinid ?? this.pinid,
      pinwaypoint: pinwaypoint ?? this.pinwaypoint,
      pincaption: pincaption ?? this.pincaption,
      pindate: pindate ?? this.pindate,
      pincolor: pincolor ?? this.pincolor,
      pincoor: pincoor ?? this.pincoor,
      pinlocation: pinlocation ?? this.pinlocation,
      pinnote: pinnote ?? this.pinnote,
      pinshape: pinshape ?? this.pinshape,
      pinphoto: pinphoto ?? this.pinphoto,
    );
  }
}

class NearByData {
  int id;
  late String name;
  late num rating;
  late LatLng coor;
  late List<double> distance;
  late String category;
  late String? note;
  late String? photoRef;
  late String? price;
  late bool state;

  NearByData(
      {required this.name,
      required this.coor,
      required this.distance,
      this.note,
      this.photoRef,
      required this.category,
      required this.id,
      required this.rating,
      this.price,
      required this.state});
}

String shapeHandler(String shape) {
  pinshape = shape;
  switch (shape) {
    case "circle":
      return svgString = '''
<?xml version="1.0" encoding="UTF-8" standalone="no"?>
<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
<svg height="100%" stroke-miterlimit="10" style="fill-rule:nonzero;clip-rule:evenodd;stroke-linecap:round;stroke-linejoin:round;" version="1.1" viewBox="0 0 76 180" width="100%" xml:space="preserve" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
<defs/>
<g>
<path d="M32 22L43.97 22L44 149L51 149L37.9156 173.735L25 149L32 149L32 22Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
<path d="M8 35.6558C8 19.0873 21.4315 5.65582 38 5.65582C54.5685 5.65582 68 19.0873 68 35.6558C68 52.2244 54.5685 65.6558 38 65.6558C21.4315 65.6558 8 52.2244 8 35.6558Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
</g>
</svg>
''';

    case "square":
      return svgString = '''
<?xml version="1.0" encoding="UTF-8" standalone="no"?>
<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
<svg height="100%" stroke-miterlimit="10" style="fill-rule:nonzero;clip-rule:evenodd;stroke-linecap:round;stroke-linejoin:round;" version="1.1" viewBox="0 0 76 180" width="100%" xml:space="preserve" xmlns="http://www.w3.org/2000/svg" xmlns:vectornator="http://vectornator.io" xmlns:xlink="http://www.w3.org/1999/xlink">
<defs/>
<g>
<path d="M32 22L43.97 22L44 149L51 149L37.9156 173.735L25 149L32 149L32 22Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
<path d="M8 6L68 6L68 66L8 66L8 6Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
</g>
</svg>
''';

    case "diamond":
      return svgString = '''
<?xml version="1.0" encoding="UTF-8" standalone="no"?>
<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
<svg height="100%" stroke-miterlimit="10" style="fill-rule:nonzero;clip-rule:evenodd;stroke-linecap:round;stroke-linejoin:round;" version="1.1" viewBox="0 0 76 180" width="100%" xml:space="preserve" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
<defs/>
<g>
<path d="M32 22L43.97 22L44 149L51 149L37.9156 173.735L25 149L32 149L32 22Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
<path d="M38 6L68 36L38 66L8 36L38 6Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
</g>
</svg>
''';

    case "star":
      return svgString = '''
<?xml version="1.0" encoding="UTF-8" standalone="no"?>
<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
<svg height="100%" stroke-miterlimit="10" style="fill-rule:nonzero;clip-rule:evenodd;stroke-linecap:round;stroke-linejoin:round;" version="1.1" viewBox="0 0 76 180" width="100%" xml:space="preserve" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
<defs/>
<g>
<path d="M32 22L43.97 22L44 149L51 149L37.9156 173.735L25 149L32 149L32 22Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
<path d="M38 3L47.2705 22.7508L68 25.918L53 41.2918L56.541 63L38 52.7508L19.459 63L23 41.2918L8 25.918L28.7295 22.7508L38 3Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
</g>
</svg>
''';

    case "heart":
      return svgString = '''
<?xml version="1.0" encoding="UTF-8" standalone="no"?>
<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
<svg height="100%" stroke-miterlimit="10" style="fill-rule:nonzero;clip-rule:evenodd;stroke-linecap:round;stroke-linejoin:round;" version="1.1" viewBox="0 0 76 180" width="100%" xml:space="preserve" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
<defs/>
<g>
<path d="M32 22L43.97 22L44 149L51 149L37.9156 173.735L25 149L32 149L32 22Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
<path d="M23.8309 7.0076C22.9785 6.98114 22.2559 7.02616 21.6403 7.10552C21.0246 7.1849 20.4213 7.30577 19.8294 7.46455C19.2374 7.6233 18.5938 7.82628 17.9308 8.11733C17.2678 8.40838 16.7214 8.70134 16.2952 8.96594C15.8689 9.23053 15.4251 9.54206 14.9516 9.91247C14.478 10.2829 13.9939 10.7091 13.5204 11.1854C13.0468 11.6617 12.6085 12.1576 12.206 12.6868C11.8035 13.216 11.3999 13.8716 10.95 14.6125C10.5002 15.3533 10.1243 16.0275 9.84012 16.6361C9.55598 17.2447 9.28275 17.9251 9.02229 18.6924C8.76183 19.4597 8.53439 20.4392 8.32129 21.6299C8.10819 22.8205 8 24.048 8 25.3181C8 26.5881 8.12477 27.9938 8.40892 29.5285C8.69305 31.0631 9.02315 32.3665 9.402 33.4778C9.78085 34.5891 10.4244 36.046 11.3005 37.8188C12.1766 39.5916 13.0019 41.0732 13.7832 42.2903C14.5646 43.5075 15.498 44.8435 16.5872 46.2723C17.6764 47.7011 18.8776 49.1642 20.1799 50.6459C21.4822 52.1277 22.9163 53.6605 24.5027 55.248C26.0891 56.8356 28.1044 58.6861 30.5196 60.8293C32.9348 62.9725 34.7045 64.5115 35.8647 65.464C37.0249 66.4166 37.6851 66.9451 37.8509 66.9981C38.0166 67.051 39.3662 66.0203 41.8524 63.93C44.3386 61.8397 46.7172 59.6962 49.0377 57.5001C51.3581 55.304 53.4982 53.097 55.4635 50.8744C57.4288 48.6518 58.8463 46.9857 59.6987 45.848C60.5511 44.7102 61.3195 43.6098 62.0061 42.5515C62.6928 41.4931 63.3419 40.4051 63.9339 39.3202C64.5258 38.2354 65.0155 37.262 65.3943 36.4153C65.7732 35.5686 66.1033 34.7612 66.3874 33.9674C66.6715 33.1736 66.9392 32.3212 67.176 31.4216C67.4128 30.5219 67.5889 29.5998 67.731 28.6472C67.873 27.6947 67.9702 26.7726 67.9938 25.8729C68.0175 24.9733 67.9717 24.0573 67.877 23.1313C67.7823 22.2052 67.6686 21.4163 67.5265 20.7813C67.3844 20.1462 67.1736 19.4597 66.9131 18.6924C66.6527 17.925 66.3794 17.2447 66.0953 16.6361C65.8112 16.0275 65.4353 15.3533 64.9854 14.6125C64.5355 13.8716 64.0917 13.2036 63.6418 12.6215C63.1919 12.0394 62.7536 11.5435 62.3274 11.1201C61.9012 10.6968 61.4006 10.2317 60.8086 9.78191C60.2166 9.33211 59.6647 8.96325 59.1437 8.67219C58.6228 8.38114 58.0361 8.12699 57.4204 7.88885C56.8048 7.65072 56.1335 7.46012 55.3759 7.30135C54.6182 7.14259 53.8095 7.03405 52.9808 7.0076C52.152 6.98114 51.3157 7.03851 50.4397 7.1708C49.5636 7.30309 48.7494 7.48751 48.0154 7.72566C47.2813 7.96379 46.5185 8.27529 45.7371 8.67219C44.9557 9.06908 44.29 9.48294 43.7217 9.87983C43.1535 10.2767 42.5557 10.7603 41.94 11.3159C41.3244 11.8716 40.4992 12.7302 39.4573 13.8944C38.9364 14.4765 38.4302 15.0422 37.9093 15.6243C37.3055 14.9364 36.7022 14.256 36.0984 13.568C34.8908 12.1922 33.7979 11.1429 32.8271 10.4021C31.8562 9.66119 30.9797 9.06908 30.1983 8.67219C29.4169 8.2753 28.6541 7.96379 27.9201 7.72566C27.186 7.48752 26.5314 7.30927 25.9631 7.20343C25.3948 7.0976 24.6833 7.03406 23.8309 7.0076Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
</g>
</svg>
''';

    default:
      return svgString = '''
<?xml version="1.0" encoding="UTF-8" standalone="no"?>
<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
<svg height="100%" stroke-miterlimit="10" style="fill-rule:nonzero;clip-rule:evenodd;stroke-linecap:round;stroke-linejoin:round;" version="1.1" viewBox="0 0 76 180" width="100%" xml:space="preserve" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
<defs/>
<g>
<path d="M32 22L43.97 22L44 149L51 149L37.9156 173.735L25 149L32 149L32 22Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
<path d="M8 35.6558C8 19.0873 21.4315 5.65582 38 5.65582C54.5685 5.65582 68 19.0873 68 35.6558C68 52.2244 54.5685 65.6558 38 65.6558C21.4315 65.6558 8 52.2244 8 35.6558Z" fill="#$colorBuffer" fill-rule="evenodd" opacity="1" stroke="#000000" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5"/>
</g>
</svg>
''';
  }
}

const routeColors = {
//Borrowed from Vibrance, colors for Polylines
  0: 0xFFE91E63,
  1: 0xFF9C27B0,
  2: 0xFF2196F3,
  3: 0xFFFFEB3B,
  4: 0xFF4CAF50,
  5: 0xFFFF9800,
  6: 0xFF8C8C8C,
  7: 0xFFE91E62,
  8: 0xFF000000
};

Future<BitmapDescriptor> bitmapDescriptorFromSvg(
    BuildContext context, String shape) async {
  double width = 75;
  double height = 175;
  final PictureInfo pictureInfo =
      await vg.loadPicture(SvgStringLoader(shapeHandler(shape)), null);
  ui.Image image =
      await pictureInfo.picture.toImage(width.toInt(), height.toInt());
  ByteData? bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  if (bytes == null) {
    pictureInfo.picture.dispose();
    image.dispose();
    return BitmapDescriptor.defaultMarker;
  }
  pictureInfo.picture.dispose();
  image.dispose();
  return BitmapDescriptor.bytes(bytes.buffer.asUint8List(),
      width: width / 2.5, height: height / 2.5);
}

Future<void> redirectURL(String url) async {
  if (!await launchUrl(Uri.parse(url))) {
    print("Error Launching Link");
  }
}

void colorToHex(Color color) {
  //Color for Flutter is parsed differently from HTML and CSS HEX Color codes which apparently SVG uses
  colorBuffer = color.toHexString().substring(2).toLowerCase();
}

List<double> latLngDifferenceToKmMiles({LatLng? inputOne, LatLng? inputTwo}) {
  if (inputOne != null && inputTwo != null) {
    //Using Harversine Formulas

    const double R =
        6371.0; //Radius of the Earth, I guess I'll Update This Later If We Take Over Mars Or Something
    double dLat = (inputOne.latitude - inputTwo.latitude) * (pi / 180);
    double dLng = (inputOne.longitude - inputTwo.longitude) * (pi / 180);

    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(inputOne.latitude * pi / 180) *
            cos(inputTwo.latitude * pi / 180) *
            sin(dLng / 2) *
            sin(dLng / 2);

    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    double d = R * c;

    //Kilometers, Miles
    return [
      double.parse(d.toStringAsFixed(2)),
      double.parse((d * 0.6213711922).toStringAsFixed(2))
    ];
  } else {
    return [0, 0];
  }
}

String priceToString(places.PriceLevel? price) {
  switch (price) {
    case places.PriceLevel.free:
      return "Free";
    case places.PriceLevel.inexpensive:
      return "Inexpensive";
    case places.PriceLevel.moderate:
      return "Moderate";
    case places.PriceLevel.expensive:
      return "Expensive";
    case places.PriceLevel.veryExpensive:
      return "Very Expensive";
    default:
      return "N/A";
  }
}

Future<Uint8List> googlePlacePhotoReftoBytes(String photoRef) async {
  try {
    return (await NetworkAssetBundle(Uri.parse(
                "https://maps.googleapis.com/maps/api/place/photo?maxwidth=400&photo_reference=$photoRef&key=$apikey"))
            .load(
                "https://maps.googleapis.com/maps/api/place/photo?maxwidth=400&photo_reference=$photoRef&key=$apikey"))
        .buffer
        .asUint8List();
  } catch (e) {
    return Uint8List(0);
  }
}

SimpleDialogOption shapeDialogOption(
    BuildContext context, String text, String selectedShape) {
  return SimpleDialogOption(
    onPressed: () {
      shape = selectedShape;
      Navigator.pop(context);
    },
    child: Text(text, style: dialogBody),
  );
}

void shapeDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
          title: Text("Pin Shape", style: dialogHeader),
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                shapeDialogOption(context, 'Circle', 'circle'),
                shapeDialogOption(context, 'Square', 'square'),
                shapeDialogOption(context, 'Diamond', 'diamond'),
                shapeDialogOption(context, 'Star', 'star'),
                shapeDialogOption(context, 'Heart', 'heart'),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Dismiss', style: dialogBody),
              onPressed: () {
                Navigator.of(context).pop();
              },
            )
          ]);
    },
  );
}

void deletePolyline(int id) {
  statepolylines.removeWhere(
      (element) => (element.polylineId) == PolylineId(id.toString()));
}

void deleteCircle(int id) {
  statecircles
      .removeWhere((element) => (element.circleId) == CircleId(id.toString()));
}

Future<void> deleteWaypoint(int pinid) async {
  int? waypointid;
  waypointid = waypoints.keys
      .firstWhere((element) => waypoints[element] == pins[pinid].pincoor);

  if (waypointid != waypoints.lastKey()!.toInt()) {
    //We Don't Want To Accidentally Double-Delete An Ending Pin

    if (waypoints.values.contains(pins[pinid].pincoor)) {
      waypoints.removeWhere((key, value) => value == pins[pinid].pincoor);
    }

    //We Want To Shift All The Waypoint ID's So We Don't Leave a Hole
    for (int i = waypointid + 1; i <= waypoints.lastKey()!.toInt(); i++) {
      waypoints[i - 1] = waypoints[i] ?? LatLng(0, 0);
    }
    waypoints.remove(waypoints.lastKey()!.toInt());

    pins[pinid].pinwaypoint = null;

    //Let's Reassign All Of The Waypoints To Accomodate For This Shift
    for (int i = pinid + 1; i < pins.length; i++) {
      if (pins[i].pinwaypoint != null) {
        pins[i].pinwaypoint = waypoints.keys
            .firstWhere((element) => waypoints[element] == pins[i].pincoor);
      }
    }
    if (filter == "") {
      await OdysseyDatabase.instance.initDBfromState();
    }
  } else {
    if (waypoints.values.contains(pins[pinid].pincoor)) {
      await OdysseyDatabase.instance.updatePinsDB(pinid + 1, null, "waypoint");
    }
  }
}

Future<bool> checkConnection(BuildContext context) async {
  if (!kIsWeb) {
    try {
      final mapsconnection = await InternetAddress.lookup('maps.google.com');
      if (mapsconnection.isNotEmpty &&
          mapsconnection[0].rawAddress.isNotEmpty) {
        print('Connected to Google Maps');
        return true;
      }
    } on SocketException catch (_) {
      print('Not Connected to Google Maps');
      scaffoldMessengerKey.currentState?.showSnackBar(SnackBar(
          duration: const Duration(milliseconds: 2000),
          content: const Text('No Internet Connection.'),
          action: SnackBarAction(
              label: 'More Info',
              onPressed: () {
                simpleDialog(
                    context,
                    "No Internet Connection",
                    "Please check your device settings",
                    "Some functionality may not be available at this time.",
                    "error");
              })));
      return false;
    } catch (e) {
      return false;
    }
  } else {
    //We're already on the web
    return true;
  }
  return false;
}

void cleanBuffers() {
  caption = "";
  captionBuffer = "";
  noteBuffer = "";
  note = "";
  addressBuffer = "";
  locationBuffer = "";
}

class SettingsPageState extends State<SettingsPage> {
  //Callback Implementation to help refresh the Map State To Invoke "SetState" From Settings Page
  VoidCallback? onUpdate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Retrieve arguments when dependencies change (e.g., on initial build)
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    // Ensure the callback is only set once
    if (args != null && args.containsKey('onUpdate') && onUpdate == null) {
      onUpdate = args['onUpdate'] as VoidCallback;
    }
  }

  Future<void> toggleMapView() async {
    switch (mapType) {
      case MapType.normal:
        setState(() {
          mapType = MapType.hybrid;
        });
        break;
      case MapType.hybrid:
        setState(() {
          mapType = MapType.normal;
        });
        break;
      case MapType.terrain:
        setState(() {
          mapType = MapType.hybrid;
        });
        break;
      case MapType.satellite:
        setState(() {
          mapType = MapType.normal;
        });
        break;
      default:
        setState(() {
          mapType = MapType.normal;
        });
    }
    await OdysseyDatabase.instance.updatePrefsDB(mapZoom, bearing, mapType);
  }

  Future<void> toggleMapModes() async {
    switch (mapType) {
      case MapType.normal:
        setState(() {
          mapType = MapType.terrain;
        });
        break;
      case MapType.satellite:
        setState(() {
          mapType = MapType.hybrid;
        });
        break;
      case MapType.terrain:
        setState(() {
          mapType = MapType.normal;
        });
        break;
      case MapType.hybrid:
        setState(() {
          mapType = MapType.satellite;
        });
        break;
      default:
        setState(() {
          mapType = MapType.normal;
        });
    }

    await OdysseyDatabase.instance.updatePrefsDB(mapZoom, bearing, mapType);
  }

  void clearAllPinsWarning(BuildContext context) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            backgroundColor: Colors.orange[800],
            title: Text("Clear All Pins?", style: dialogHeader),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  Text("This Will Also Clear The Journal And Waypoints",
                      style: dialogBody),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Cancel', style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
              TextButton(
                child: Text('OK', style: dialogBody),
                onPressed: () async {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  await clearStateMarkers();
                },
              )
            ]);
      },
    );
  }

  void clearAllWaypointsWarning(BuildContext context) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            backgroundColor: Colors.orange[800],
            title: Text("Clear All Waypoints?", style: dialogHeader),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  Text("Are You Sure You Want To Clear All Waypoints?",
                      style: dialogBody),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Cancel', style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
              TextButton(
                child: Text('OK', style: dialogBody),
                onPressed: () async {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  await clearStatePolylines();
                },
              )
            ]);
      },
    );
  }

  void clearAllPhotosWarning(BuildContext context) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            backgroundColor: Colors.orange[800],
            title: Text("Clear All Photos?", style: dialogHeader),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  Text("Are You Sure You Want To Clear All Photos From Pins?",
                      style: dialogBody),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Cancel', style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
              TextButton(
                child: Text('OK', style: dialogBody),
                onPressed: () async {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  await clearStatePhotos();
                },
              )
            ]);
      },
    );
  }

  void manageWaypointsDialog(BuildContext context) {
    showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
              title: Text(
                "Manage Wayponts",
                style: dialogHeader,
              ),
              content: SingleChildScrollView(
                child: ListBody(
                    children:
                        List<Widget>.generate(waypoints.length, (int index) {
                  try {
                    return ListTile(
                      onTap: () async {
                        Navigator.pop(context);
                        showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                  title: Text(
                                    "Options",
                                    style: dialogHeader,
                                  ),
                                  content: SingleChildScrollView(
                                      child: ListBody(children: [
                                    SimpleDialogOption(
                                      onPressed: () async {
                                        Navigator.pop(context);
                                        Navigator.pop(context);

                                        int waypointToPinId = pins
                                            .firstWhere((element) =>
                                                element.pincoor ==
                                                waypoints[index + 1])
                                            .pinid;

                                        await deleteWaypoint(waypointToPinId);
                                        onUpdate?.call();
                                      },
                                      child: Text('Delete Waypoint',
                                          style: GoogleFonts.quicksand(
                                              fontWeight: FontWeight.w600,
                                              color: Colors.red)),
                                    ),
                                  ])),
                                  actions: <Widget>[
                                    TextButton(
                                      child: Text('Dismiss', style: dialogBody),
                                      onPressed: () {
                                        Navigator.pop(context);
                                      },
                                    )
                                  ]);
                            });
                      },
                      title: Text("Waypoint - Point ${index + 1}",
                          style: GoogleFonts.quicksand(
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          )),
                      subtitle: Text(
                          pins
                              .firstWhere((element) =>
                                  element.pincoor == waypoints[index + 1])
                              .pinlocation,
                          style: GoogleFonts.quicksand(
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          )),
                    );
                  } catch (e) {
                    return ListTile(
                      title: Text("<Invalid Waypoint>",
                          style: GoogleFonts.quicksand(
                            fontWeight: FontWeight.w600,
                            color: Colors.red,
                          )),
                    );
                  }
                })),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('Delete All', style: dialogBody),
                  onPressed: () {
                    Navigator.pop(context);
                    clearAllWaypointsWarning(context);
                  },
                ),
                TextButton(
                  child: Text('Dismiss', style: dialogBody),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                )
              ]);
        });
  }

  Future<void> clearStateMarkers() async {
    cleanBuffers();
    statemarkers = {};
    statepolylines = {};
    journal = [];
    pinCounter = 0;
    waypointCounter = 0;
    pins.clear();
    waypoints.clear();
    await OdysseyDatabase.instance
        .updatePrefsDB(defaultMapZoom, defaultBearing, defaultMapType);
    await OdysseyDatabase.instance.clearPinsDB();
    onUpdate?.call();
  }

  Future<void> clearStatePolylines() async {
    cleanBuffers();
    statepolylines = {};
    waypointCounter = 0;
    waypoints.clear();
    await OdysseyDatabase.instance.clearWaypointsDB();
    onUpdate?.call();
  }

  Future<void> clearStatePhotos() async {
    cleanBuffers();
    statemarkers = {};
    statepolylines = {};
    journal = [];
    pinCounter = 0;
    waypointCounter = 0;
    pins.clear();
    waypoints.clear();
    await OdysseyDatabase.instance.clearPhotosDB();
    onUpdate?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor:
            MediaQuery.of(context).platformBrightness == Brightness.light
                ? lightMode.withValues(alpha: 1)
                : darkMode.withValues(alpha: 1),
        appBar: AppBar(
          title: Text("Settings",
              style: GoogleFonts.quicksand(fontWeight: FontWeight.w700)),
        ),
        body: SingleChildScrollView(
            child: Column(children: [
          Card(
            color: Colors.blue[50],
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                (kIsWeb)
                    ? ListTile(
                        leading: Icon(Icons.info),
                        title: Text("$sku (Web, Beta)",
                            style: GoogleFonts.quicksand(
                                color: Colors.black,
                                fontWeight: FontWeight.w500)),
                        subtitle: Text("Version $version, ($release)",
                            style: GoogleFonts.quicksand(
                                color: Color.fromRGBO(81, 81, 81, 1),
                                fontWeight: FontWeight.w500)),
                      )
                    : ListTile(
                        leading: Icon(Icons.info),
                        title: Text(sku,
                            style: GoogleFonts.quicksand(
                                color: Colors.black,
                                fontWeight: FontWeight.w500)),
                        subtitle: Text("Version $version ($release)",
                            style: GoogleFonts.quicksand(
                                color: Color.fromRGBO(81, 81, 81, 1),
                                fontWeight: FontWeight.w500)),
                      )
              ],
            ),
          ),
          Card(
              color: Colors.blue[50],
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ListTile(
                    leading: Icon(Icons.person),
                    title: Text("With 💝 by Kevin George",
                        style: GoogleFonts.quicksand(
                            color: Colors.black, fontWeight: FontWeight.w500)),
                    subtitle: Text("http://kgeok.github.io/",
                        style: GoogleFonts.quicksand(
                            color: Color.fromRGBO(81, 81, 81, 1),
                            fontWeight: FontWeight.w500)),
                    onTap: () => redirectURL("https://kgeok.github.io"),
                  ),
                ],
              )),
          Card(
              child: Column(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                debug
                    ? ListTile(
                        leading: Icon(Icons.settings_applications_sharp),
                        title: Text("Debug Menu - INTERNAL",
                            style: GoogleFonts.quicksand(
                                color: Colors.black,
                                fontWeight: FontWeight.w500)),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const DebugPage())),
                      )
                    : SizedBox(),
                ListTile(
                  leading: Icon(Icons.group),
                  title: Text("Acknowledgements",
                      style: GoogleFonts.quicksand(
                          color: Colors.black, fontWeight: FontWeight.w500)),
                  onTap: () => showLicensePage(
                      context: context,
                      useRootNavigator: false,
                      applicationName: sku,
                      applicationVersion: version,
                      applicationLegalese: "Kevin George"),
                ),
                ListTile(
                  leading: Icon(Icons.lock),
                  title: Text("Privacy Policy",
                      style: GoogleFonts.quicksand(
                          color: Colors.black, fontWeight: FontWeight.w500)),
                  onTap: () => redirectURL(
                      "https://github.com/kgeok/Odyssey/blob/main/PrivacyPolicy.pdf"),
                ),
                ListTile(
                  leading: Icon(Icons.flag),
                  title: Text("Quick Start",
                      style: GoogleFonts.quicksand(
                          color: Colors.black, fontWeight: FontWeight.w500)),
                  onTap: () => helpDialog(context),
                ),
              ])),
          Card(
              child: Column(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                ListTile(
                  leading: Icon(Icons.view_in_ar),
                  subtitle: Text(mapTypeToString(mapType),
                      style: GoogleFonts.quicksand(
                          color: Color.fromRGBO(81, 81, 81, 1),
                          fontWeight: FontWeight.w500)),
                  title: Text("Toggle Map View",
                      style: GoogleFonts.quicksand(
                          color: Colors.black, fontWeight: FontWeight.w500)),
                  onTap: () async {
                    Navigator.pop(context);
                    await toggleMapView();
                    onUpdate?.call();
                  },
                ),
                ListTile(
                  leading: Icon(Icons.travel_explore),
                  title: Text("Toggle Map Details",
                      style: GoogleFonts.quicksand(
                          color: Colors.black, fontWeight: FontWeight.w500)),
                  onTap: () async {
                    Navigator.pop(context);
                    await toggleMapModes();
                    onUpdate?.call();
                  },
                )
              ])),
          (!kIsWeb)
              ? Card(
                  child: Column(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                      ListTile(
                        leading: Icon(Icons.flashlight_on),
                        subtitle: Text(camFlashlight ? "On" : "Off",
                            style: GoogleFonts.quicksand(
                                color: Color.fromRGBO(81, 81, 81, 1),
                                fontWeight: FontWeight.w500)),
                        title: Text("Toggle \"Scan QR Code\" Flashlight",
                            style: GoogleFonts.quicksand(
                                color: Colors.black,
                                fontWeight: FontWeight.w500)),
                        onTap: () {
                          Navigator.pop(context);
                          camFlashlight = !camFlashlight;
                          onUpdate?.call();
                        },
                      ),
                      ListTile(
                        leading: Icon(Icons.zoom_in_map),
                        subtitle: Text(camAutozoom ? "On" : "Off",
                            style: GoogleFonts.quicksand(
                                color: Color.fromRGBO(81, 81, 81, 1),
                                fontWeight: FontWeight.w500)),
                        title: Text("Toggle \"Scan QR Code\" Auto Zoom",
                            style: GoogleFonts.quicksand(
                                color: Colors.black,
                                fontWeight: FontWeight.w500)),
                        onTap: () {
                          Navigator.pop(context);
                          camAutozoom = !camAutozoom;
                          onUpdate?.call();
                        },
                      )
                    ]))
              : Card(
                  child: Column(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                      ListTile(
                        leading: Icon(Icons.launch),
                        title: Text("Open $sku (Web, Legacy)",
                            style: GoogleFonts.quicksand(
                                color: Colors.black,
                                fontWeight: FontWeight.w500)),
                        onTap: () {
                          redirectURL(
                              "https://kgeok.github.io/Odyssey/Legacy/");
                        },
                      )
                    ])),
          Card(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ListTile(
                leading: Icon(Icons.file_copy),
                title: Text("Copy Journal Contents",
                    style: GoogleFonts.quicksand(
                        color: Colors.black, fontWeight: FontWeight.w500)),
                onTap: () {
                  final StringBuffer clipBoard = StringBuffer();
                  for (final pin in pins) {
                    clipBoard
                      ..writeln(pin.pincaption)
                      ..writeln(pin.pinlocation)
                      ..writeln(pin.pinnote)
                      ..writeln(pin.pindate)
                      ..writeln("(${locationToString(pin.pincoor)})")
                      ..writeln(pin.pinshape.toUpperCase())
                      ..writeln()
                      ..writeln();
                  }
                  Clipboard.setData(ClipboardData(text: clipBoard.toString()));
                  scaffoldMessengerKey.currentState?.showSnackBar(
                      const SnackBar(content: Text('Copied to Clipboard.')));
                },
              ),
              ListTile(
                leading: Icon(Icons.upload_file),
                title: Text("Import Journal Contents",
                    style: GoogleFonts.quicksand(
                        color: Colors.black, fontWeight: FontWeight.w500)),
                onTap: () {
                  final TextEditingController noteTextController =
                      TextEditingController(text: "");
                  showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                            title: Text('Import Journal Content',
                                style: GoogleFonts.quicksand(
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                            content: SingleChildScrollView(
                              child: ListBody(
                                children: [
                                  Padding(
                                      padding: EdgeInsets.all(5.0),
                                      child: Text(
                                        "Import Each Entry As A New Line",
                                        style: GoogleFonts.quicksand(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white),
                                      )),
                                  Padding(
                                      padding: EdgeInsets.all(5.0),
                                      child: Text(
                                        "Color HEX Must Be 6-digit Alphanumeric",
                                        style: GoogleFonts.quicksand(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white),
                                      )),
                                  Padding(
                                      padding: EdgeInsets.all(5.0),
                                      child: Text(
                                        "Example:\n<Caption>; <Note>; <Latitude>; <Longitude>; <Color HEX>; <Shape>",
                                        style: GoogleFonts.quicksand(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white),
                                      )),
                                  SizedBox(height: 10),
                                  SizedBox(
                                      height: 100,
                                      child: TextField(
                                        controller: noteTextController,
                                        autofocus: true,
                                        keyboardType: TextInputType.multiline,
                                        maxLines:
                                            100, //Only Allowing For 100 New Entries
                                        //expands: true,
                                        decoration: InputDecoration(
                                            fillColor: Colors.grey[300],
                                            filled: true,
                                            border: const OutlineInputBorder()),
                                      )),
                                ],
                              ),
                            ),
                            actions: <Widget>[
                              TextButton(
                                child: Text('Cancel',
                                    style: GoogleFonts.quicksand(
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white)),
                                onPressed: () {
                                  if (!context.mounted) return;
                                  Navigator.of(context).pop();
                                },
                              ),
                              TextButton(
                                child: Text('OK',
                                    style: GoogleFonts.quicksand(
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white)),
                                onPressed: () async {
                                  Navigator.pop(context);
                                  try {
                                    String fullImport = noteTextController.text;
                                    List<String> lines = fullImport
                                        .split('\n')
                                        .map((line) => line.trim())
                                        .where((line) => line.isNotEmpty)
                                        .toList();
                                    for (String line in lines) {
                                      List<String> elements =
                                          line.split(RegExp(r'; ?'));
                                      if (elements.length < 6) continue;
                                      if ((!hexColorRegexWeb
                                          .hasMatch(elements[4]))) {
                                        elements[4] = defaultPinColor;
                                      }
                                      Color color = Color(int.tryParse(
                                              "0xff${elements[4].replaceAll('#', '').toLowerCase()}") ??
                                          int.parse(defaultPinColor));
                                      LatLng latLng = LatLng(
                                          double.tryParse(elements[2]) ?? 0.0,
                                          double.tryParse(elements[3]) ?? 0.0);
                                      String shape = elements[5].toLowerCase();
                                      const validShapes = {
                                        'circle',
                                        'square',
                                        'diamond',
                                        "star",
                                        "heart"
                                      };

                                      if (!validShapes.contains(shape)) {
                                        shape = defaultPinShape;
                                      }
                                      pinCounter++;
                                      await OdysseyDatabase.instance.addPinDB(
                                          pinCounter,
                                          elements[0],
                                          date,
                                          color,
                                          shape,
                                          latLng,
                                          "Location N/A",
                                          elements[1],
                                          null,
                                          null);
                                    }
                                  } catch (e) {
                                    simpleDialog(
                                        context,
                                        "Error Importing",
                                        "There Was An Error With Importing Entries",
                                        "Please Check Content And Try Again",
                                        "error");
                                  }
                                  onUpdate?.call();
                                  //reenumerateState();
                                },
                              )
                            ]);
                      }).whenComplete(() {
                    noteTextController.dispose();
                  });
                },
              ),
              ListTile(
                leading: Icon(Icons.draw_rounded),
                title: Text("Manage Waypoints",
                    style: GoogleFonts.quicksand(
                        color: Colors.black, fontWeight: FontWeight.w500)),
                onTap: () {
                  if (waypoints.isNotEmpty) {
                    manageWaypointsDialog(context);
                  } else {
                    simpleDialog(
                        context,
                        "No Waypoints",
                        "Add A Waypoint First To Manage Waypoints.",
                        "You Can Add A Waypoint By Opening A Journal Entry And Going To \"Options\"",
                        "info");
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.hide_image),
                title: Text("Clear All Pin Photos",
                    style: GoogleFonts.quicksand(
                        color: Colors.red, fontWeight: FontWeight.w500)),
                onTap: () {
                  clearAllPhotosWarning(context);
                },
              ),
              ListTile(
                leading: Icon(Icons.location_off),
                subtitle: pins.length == 1
                    ? Text("Clear ${pins.length} Pin",
                        style: GoogleFonts.quicksand(
                            color: Color.fromRGBO(81, 81, 81, 1),
                            fontWeight: FontWeight.w500))
                    : Text("Clear All ${pins.length} Pins",
                        style: GoogleFonts.quicksand(
                            color: Color.fromRGBO(81, 81, 81, 1),
                            fontWeight: FontWeight.w500)),
                title: Text("Clear All Pins",
                    style: GoogleFonts.quicksand(
                        color: Colors.red, fontWeight: FontWeight.w500)),
                onTap: () {
                  clearAllPinsWarning(context);
                },
              ),
            ],
          )),
          SizedBox(height: 50)
        ])));
  }
}

class OdysseyMainState extends State<OdysseyMain> {
  Future<void> populateMapfromState({bool startup = false}) async {
    (!kIsWeb)
        ? await OdysseyDatabase.instance.initStatefromDB()
        : await OdysseyDatabaseWeb.instance.initStatefromDB();

    Set<Marker> tempMarkers = {};
    Set<Polyline> tempPolylines = {};
    List<int> tempJournal = [];

    if (!mounted) return;

    setState(() {
      statemarkers.clear();
      statepolylines.clear();
      journal.clear();
      waypoints.clear();
    });

    int pinCounterBuffer =
        pinCounter; //I need to freeze the state of the counter so that it doesn't keep iterating on append
    for (int i = 0; i < pinCounterBuffer; i++) {
      pincolor = pins[i].pincolor;
      colorToHex(pincolor);
      pickerColor = pincolor;
      shape = pins[i].pinshape;
      if (!mounted) return;
      BitmapDescriptor bitmapDescriptor =
          await bitmapDescriptorFromSvg(context, shape);
      caption = pins[i].pincaption ?? "";
      note = pins[i].pinnote ?? "";
      if (pins[i].pinlocation == "Location N/A") {
        //Correction for if we didn't fine a location before due to connection issues, etc.
        pins[i].pinlocation = await reverseGeocoder(pins[i].pincoor);
        await OdysseyDatabase.instance
            .updatePinsDB(i + 1, pins[i].pinlocation, "location");
      }

      tempMarkers.add(
        Marker(
            markerId: MarkerId((i + 1).toString()),
            position: pins[i].pincoor,
            draggable: true,
            onDragEnd: (newPos) async {
              await OdysseyDatabase.instance
                  .updatePinsDB(i + 1, newPos, "latlng");
              await OdysseyDatabase.instance.updatePinsDB(
                  i + 1, await reverseGeocoder(newPos), "location");
              await reenumerateState();
              cleanBuffers();
            },
            infoWindow: InfoWindow(
              title: pins[i].pinlocation,
              snippet: caption,
            ),
            icon: bitmapDescriptor),
      );
      final waypointIndex = pins[i].pinwaypoint;
      if (waypointIndex != null) {
        //Let's do a compare, we want all the keys from highest to lowest
        waypoints[waypointIndex] = pins[i].pincoor;
      }
      tempJournal.add(i - 1);

      center = pins[i]
          .pincoor; //For whatever reason this was the only way that Center sticks after every cycle
      print("Restored Pin: ${i + 1}");
    }
    if (waypoints.isNotEmpty) {
      tempPolylines.add(Polyline(
          polylineId: PolylineId(waypointCounter.toString()),
          points: (waypoints.values.toList()),
          width: 5,
          color: Color(int.parse(
              routeColors[Random().nextInt(routeColors.length - 1)]
                  .toString()))));
    }

    if (!mounted) return;

    setState(() {
      statemarkers = tempMarkers;
      statepolylines = tempPolylines;
      journal = tempJournal;
    });

    if (startup) {
      //We only want to move the camera when the app is started up otherwise it causes too much movement
      mapController.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: center,
            bearing: bearing,
            zoom: mapZoom,
          ),
        ),
      );
    }
    cleanBuffers();
  }

  Future<void> appendMarker(LatLng latLng) async {
    pinCounter++;
    BitmapDescriptor bitmapDescriptor =
        await bitmapDescriptorFromSvg(context, shape);
    //Adding Entry here...
    locationBuffer = await reverseGeocoder(latLng);

    pins.add(PinData(
        pinid: pinCounter,
        pincolor: pincolor,
        pincoor: latLng,
        pindate: date,
        pinnote: note,
        pincaption: caption,
        pinshape: shape,
        pinlocation: locationBuffer));

    (!kIsWeb)
        ? await OdysseyDatabase.instance.addPinDB(pinCounter, caption, date,
            pincolor, shape, latLng, locationBuffer, note, null, null)
        : await OdysseyDatabaseWeb.instance.addPinDB(pinCounter, caption, date,
            pincolor, shape, latLng, locationBuffer, note, null, null);

    if (!mounted) return;

    setState(() {
      journal.add(pinCounter - 1);
      statemarkers.add(
        Marker(
            markerId: MarkerId(pinCounter.toString()),
            position: latLng,
            draggable: true,
            onDragEnd: (newPos) async {
              //We need to find this Pin's ID because it's not sticky, kind of a dumb way of doing it but
              Marker pinCounterBuffer = statemarkers
                  .firstWhere((marker) => marker.position == latLng);
              if (!kIsWeb) {
                await OdysseyDatabase.instance.updatePinsDB(
                    int.parse(pinCounterBuffer.markerId.value),
                    newPos,
                    "latlng");
                await OdysseyDatabase.instance.updatePinsDB(
                    int.parse(pinCounterBuffer.markerId.value),
                    await reverseGeocoder(newPos),
                    "location");
              } else {
                //TODO: Finish Implementation of updatePinsDB For Web
                /* OdysseyDatabaseWeb.instance.updatePinsDB(
                    int.parse(pinCounterBuffer.markerId.value),
                    newPos,
                    "latlng"); */
              }
              await reenumerateState();
              cleanBuffers();
            },
            infoWindow: InfoWindow(
              title: locationBuffer,
              snippet: caption,
            ),
            icon: bitmapDescriptor),
      );
    });

    mapZoom = await mapController.getZoomLevel();
    //await OdysseyDatabase.instance.updatePrefsDB(mapZoom, bearing, mapType);
    cleanBuffers();
  }

  Future<void> appendPolyline(LatLng latLng) async {
    late int id;
    setState(() {
      if (waypoints.values.contains(latLng)) {
        waypoints.removeWhere((key, value) => value == latLng);
      }
      statepolylines.clear();
      waypointCounter++;
      waypoints[waypointCounter] = latLng;

      statepolylines.add(Polyline(
          polylineId: PolylineId(waypointCounter.toString()),
          points: (waypoints.values.toList()),
          width: 5,
          color: Color(int.parse(
              routeColors[Random().nextInt(routeColors.length - 1)]
                  .toString()))));
      id = pins.firstWhere((element) => element.pincoor == latLng).pinid;
      pins[id].pinwaypoint = waypointCounter;
    });
    await OdysseyDatabase.instance
        .updatePinsDB(id + 1, waypointCounter, "waypoint");
    scaffoldMessengerKey.currentState?.showSnackBar(const SnackBar(
      content: Text('Waypoint Set.'),
    ));
  }

  Future<String> reverseGeocoder(LatLng latLng) async {
    try {
      final Geocoding geocoding = Geocoding();
      List<Placemark> placeMarks = await geocoding.placemarkFromCoordinates(
          latLng.latitude, latLng.longitude);
      if (placeMarks.isNotEmpty) {
        final Placemark placeMark = placeMarks[0];
        if (placeMark.locality != null &&
            placeMark.administrativeArea != null &&
            placeMark.isoCountryCode != null) {
          if (placeMark.street != null && placeMark.street!.isNotEmpty) {
            return "${placeMark.street}: ${placeMark.locality} ${placeMark.administrativeArea} ${placeMark.isoCountryCode}";
          } else if (placeMark.thoroughfare != null &&
              placeMark.thoroughfare!.isNotEmpty) {
            return "${placeMark.thoroughfare}: ${placeMark.locality} ${placeMark.administrativeArea} ${placeMark.isoCountryCode}";
          } else {
            return "${placeMark.locality} ${placeMark.administrativeArea} ${placeMark.isoCountryCode}";
          }
        }
        return placeMark.name ?? "Location N/A";
      }
      return "Location N/A";
    } catch (e) {
      print("Unable To Get Location: $e");
      return "Location N/A";
    }
  }

  Future<void> geocoder(String address) async {
    try {
      final Geocoding geocoding = Geocoding();
      List<Location> locations = await geocoding.locationFromAddress(address);
      if (locations.isNotEmpty) {
        await appendMarker(
            LatLng(locations[0].latitude, locations[0].longitude));
      } else {
        if (!mounted) return;
        simpleDialog(
            context,
            "Address Invalid",
            "The address you entered couldn't be found, check and try again.",
            "",
            "error");
      }
    } on PlatformException {
      if (!mounted) return;
      simpleDialog(context, "An Error Occurred",
          "Check your Connection or Settings.", "", "error");
    } catch (e) {
      if (!mounted) return;
      simpleDialog(context, "An Error Occurred",
          "Check your Connection or Settings.", "", "error");
    }
  }

  Future<String> autofillJournalEntry(
      String type, LatLng latLng, int id) async {
    switch (type) {
      case "caption":
        try {
          final Geocoding geocoding = Geocoding();
          List<Placemark> placeMarks = await geocoding.placemarkFromCoordinates(
              latLng.latitude, latLng.longitude);
          if (placeMarks.isNotEmpty) {
            return placeMarks[0].name ?? pins[id - 1].pindate ?? "";
          }
          return pins[id - 1].pindate ?? ""; // Fallback to date if no name
        } catch (e) {
          print("Unable To Get Location To Autofill Caption: $e");
          return pins[id - 1].pindate ?? "";
        }
      case "note":
        return "Pin $id, Created on ${pins[id - 1].pindate}";
      default:
        return "";
    }
  }

  Widget photoDisplay(Uint8List? bytes) {
    //Only Display The Photo If There's Data
    if (bytes == null || bytes.isEmpty) {
      return SizedBox.shrink();
    } else {
      return Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 15),
          child: Container(
              height: 200,
              decoration: BoxDecoration(
                  image: DecorationImage(
                      image: MemoryImage(bytes), fit: BoxFit.contain))));
    }
  }

  Widget journalEntry(
      final String caption,
      final Color color,
      final String subtitle,
      final LatLng latlng,
      final String date,
      final String note,
      final String shape,
      final Uint8List? photo,
      int id) {
    final bool isLight = color.computeLuminance() > 0.5;
    final Color contentColor = isLight ? Colors.black : Colors.white;
    LatLng target = latlng;
    return Center(
        child: Wrap(
      direction: Axis.vertical,
      spacing: 4,
      children: [
        InkWell(
            splashColor: color,
            highlightColor: color,
            onTap: () {
              // No OnTap For Welcome Entry
              if (id != -1) {
                journalDialog(context, caption, subtitle, latlng, color, date,
                    note, shape, photo, id);
                mapController.animateCamera(
                    CameraUpdate.newCameraPosition(CameraPosition(
                  target: target,
                  bearing: bearing,
                  zoom: mapZoom,
                )));
              }
            },
            child: AnimatedOpacity(
                duration: const Duration(milliseconds: 500),
                opacity: 0.9,
                child: Container(
                    padding: const EdgeInsets.fromLTRB(2, 0, 0, 2),
                    decoration: ShapeDecoration(
                        shadows: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            spreadRadius: 5,
                            blurRadius: 10,
                            offset: const Offset(
                                0, 3), // changes position of shadow
                          ),
                        ],
                        color: color,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10))),
                    height: 85.0,
                    width: 292.5,
                    child: Center(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                          Text(caption,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              maxLines: 1,
                              style: GoogleFonts.quicksand(
                                  fontWeight: FontWeight.w700,
                                  color: contentColor,
                                  fontSize: 20)),
                          Text(subtitle,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              maxLines: 1,
                              style: GoogleFonts.quicksand(
                                  fontWeight: FontWeight.w500,
                                  color: contentColor,
                                  fontSize: 18))
                        ]))))),
        const SizedBox(height: 2.5),
      ],
    ));
  }

  //Journal Dialog is long because each of these set of widgets are generated at once for each pin in real-time
  void journalDialog(
      BuildContext context,
      String caption,
      String location,
      LatLng latlng,
      Color color,
      String date,
      String note,
      String shape,
      Uint8List? photo,
      int id) {
    final bool isLight = color.computeLuminance() > 0.5;
    final Color contentColor = isLight ? Colors.black : Colors.white;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            backgroundColor: color,
            title: Text(caption,
                style: GoogleFonts.quicksand(
                    fontWeight: FontWeight.w700, color: contentColor)),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  photoDisplay(photo),
                  const SizedBox(height: 10),
                  Text(location,
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: contentColor)),
                  const SizedBox(height: 10),
                  Text(locationToString(latlng),
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: contentColor)),
                  const SizedBox(height: 10),
                  Text(date.toString(),
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: contentColor)),
                  const SizedBox(height: 10),
                  Text(note.toString(),
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: contentColor)),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text("Full Map",
                    style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.w600, color: contentColor)),
                onPressed: () {
                  Navigator.of(context).pop();
                  showMapOptionsDialog(context, latlng);
                },
              ),
              TextButton(
                child: Text("Options",
                    style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.w600, color: contentColor)),
                onPressed: () async {
                  if (filter == "") {
                    showJournalOptionsBottomSheet(context, caption, location,
                        latlng, color, date, note, shape, photo, id);
                  } else {
                    final dbid = await OdysseyDatabase.instance
                            .getPinByLatLngDB(latlng) ??
                        id;
                    if (!context.mounted) return;
                    showJournalOptionsBottomSheet(context, caption, location,
                        latlng, color, date, note, shape, photo, dbid);
                  }
                },
              ),
              TextButton(
                child: Text("Dismiss",
                    style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.w600, color: contentColor)),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              )
            ]);
      },
    );
  }

  void nearbyDialog(BuildContext context, String caption, String location,
      LatLng latlng, String rating, String price, Uint8List? photo) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            title: Text(caption, style: dialogHeader),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  photoDisplay(photo),
                  const SizedBox(height: 10),
                  Text(location, style: dialogBody),
                  const SizedBox(height: 10),
                  Text(locationToString(latlng), style: dialogBody),
                  const SizedBox(height: 10),
                  Text("Rating: ${rating.toString()}/5", style: dialogBody),
                  const SizedBox(height: 10),
                  Text("Pricing: $price", style: dialogBody),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text("Full Map", style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                  showMapOptionsDialog(context, latlng);
                },
              ),
              TextButton(
                child: Text("Dismiss", style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              )
            ]);
      },
    );
  }

  void showMapOptionsDialog(BuildContext context, LatLng latlng) {
    if (kIsWeb) {
      redirectURL(
          "https://maps.google.com/maps?q=${latlng.latitude},${latlng.longitude}");
      return;
    }
    if (Platform.isIOS || Platform.isMacOS) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
              title: Text("Open", style: dialogHeader),
              content: SingleChildScrollView(
                child: ListBody(
                  children: [
                    SimpleDialogOption(
                      onPressed: () {
                        Navigator.pop(context);
                        launchUrl(
                            Uri.parse(
                                "https://maps.apple.com/?q=${latlng.latitude},${latlng.longitude}"),
                            mode: LaunchMode.externalApplication);
                      },
                      child: Text('Apple Maps (App)', style: dialogBody),
                    ),
                    SimpleDialogOption(
                      onPressed: () {
                        Navigator.pop(context);
                        launchUrl(
                            Uri.parse(
                                "comgooglemaps://?center=${latlng.latitude},${latlng.longitude}"),
                            mode: LaunchMode.externalApplication);
                      },
                      child: Text('Google Maps (App)', style: dialogBody),
                    ),
                    SimpleDialogOption(
                      onPressed: () {
                        Navigator.pop(context);
                        redirectURL(
                            "https://maps.google.com/maps?q=${latlng.latitude},${latlng.longitude}");
                      },
                      child: Text('Google Maps (Web)', style: dialogBody),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('Cancel', style: dialogBody),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                )
              ]);
        },
      );
    } else if (Platform.isAndroid || Platform.isFuchsia) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
              title: Text("Open", style: dialogBody),
              content: SingleChildScrollView(
                child: ListBody(
                  children: [
                    SimpleDialogOption(
                      onPressed: () {
                        Navigator.pop(context);
                        redirectURL(
                            "geo:${latlng.latitude},${latlng.longitude}");
                      },
                      child: Text('Google Maps (App)', style: dialogBody),
                    ),
                    SimpleDialogOption(
                      onPressed: () {
                        Navigator.pop(context);
                        redirectURL(
                            "https://maps.google.com/maps?q=${latlng.latitude},${latlng.longitude}");
                      },
                      child: Text('Google Maps (Web)', style: dialogBody),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('Cancel', style: dialogBody),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                )
              ]);
        },
      );
    } else {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
              title: Text("Open", style: dialogBody),
              content: SingleChildScrollView(
                child: ListBody(
                  children: [
                    SimpleDialogOption(
                      onPressed: () {
                        Navigator.pop(context);
                        redirectURL(
                            "https://maps.google.com/maps?q=${latlng.latitude},${latlng.longitude}");
                      },
                      child: Text('Google Maps (Web)', style: dialogBody),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('Cancel', style: dialogBody),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                )
              ]);
        },
      );
    }
  }

  void showShareOptionsBottomSheet(
      BuildContext context,
      final String caption,
      final String location,
      final LatLng latlng,
      final Color color,
      final String shape,
      final String date,
      final String note) {
    showModalBottomSheet(
        context: context,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.0),
        ),
        constraints: BoxConstraints(maxWidth: 500),
        builder: (BuildContext context) {
          final bool isLight = color.computeLuminance() > 0.5;
          final Color contentColor = isLight ? Colors.black : Colors.white;
          return Container(
              constraints: BoxConstraints(maxWidth: 500),
              child: SingleChildScrollView(
                  child: ListBody(children: <Widget>[
                ListTile(
                  title: Text("Copy Entry",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.black)),
                  onTap: () {
                    Navigator.pop(context);
                    Clipboard.setData(ClipboardData(
                        text: "${"$caption $location"}, $date $note"));
                    scaffoldMessengerKey.currentState?.showSnackBar(
                        const SnackBar(content: Text('Copied to Clipboard.')));
                  },
                ),
                ListTile(
                  title: Text("Copy Address",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.black)),
                  onTap: () {
                    Navigator.pop(context);
                    Clipboard.setData(ClipboardData(text: location));
                    scaffoldMessengerKey.currentState?.showSnackBar(
                        const SnackBar(content: Text('Copied to Clipboard.')));
                  },
                ),
                ListTile(
                  title: Text("Show QR Code",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.black)),
                  onTap: () {
                    Navigator.pop(context);
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                            backgroundColor: color,
                            title: Text('QR Code',
                                style: GoogleFonts.quicksand(
                                    fontWeight: FontWeight.w700,
                                    color: contentColor)),
                            content: SingleChildScrollView(
                              child: ListBody(
                                children: [
                                  Text(
                                    "Open Odyssey On Another Device And Scan QR Code",
                                    style: GoogleFonts.quicksand(
                                        fontWeight: FontWeight.w600,
                                        color: contentColor),
                                  ),
                                  const SizedBox(height: 15),
                                  generateQRcode(
                                      caption, note, latlng, color, shape)
                                ],
                              ),
                            ),
                            actions: <Widget>[
                              TextButton(
                                child: Text('Dismiss',
                                    style: GoogleFonts.quicksand(
                                        fontWeight: FontWeight.w700,
                                        color: contentColor)),
                                onPressed: () {
                                  Navigator.of(context).pop();
                                },
                              )
                            ]);
                      },
                    );
                  },
                ),
                ListTile(
                  title: Text("",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.black)),
                  onTap: () {},
                ),
              ])));
        });
  }

  SimpleDialogOption editShapeOption(BuildContext context, String text,
      String selectedShape, int id, Color color) {
    final bool isLight = color.computeLuminance() > 0.5;
    final Color contentColor = isLight ? Colors.black : Colors.white;
    return SimpleDialogOption(
      onPressed: () async {
        Navigator.pop(context);
        await OdysseyDatabase.instance.updatePinsDB(id, selectedShape, "shape");
        await reenumerateState();
      },
      child: Text(text,
          style: GoogleFonts.quicksand(
              fontWeight: FontWeight.w700, color: contentColor)),
    );
  }

  void showEditShapeDialog(
      BuildContext context, int id, Color color, LatLng latLng) {
    final bool isLight = color.computeLuminance() > 0.5;
    final Color contentColor = isLight ? Colors.black : Colors.white;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            backgroundColor: color,
            title: Text("Pin Shape",
                style: GoogleFonts.quicksand(
                    fontWeight: FontWeight.w700, color: contentColor)),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  editShapeOption(context, 'Circle', 'circle', id, color),
                  editShapeOption(context, 'Square', 'square', id, color),
                  editShapeOption(context, 'Diamond', 'diamond', id, color),
                  editShapeOption(context, 'Star', 'star', id, color),
                  editShapeOption(context, 'Heart', 'heart', id, color),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Dismiss',
                    style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.w700, color: contentColor)),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              )
            ]);
      },
    );
  }

  void filterEntriesByArea(BuildContext context) {
    List<String> filteredAreas = [];
    for (final pin in pins) {
      String cleanItem = pin.pinlocation;
      if (cleanItem.contains(":")) {
        List cleanItemBuffer = cleanItem
            .split(": ")
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList();
        if (cleanItemBuffer.length >= 2 &&
            !filteredAreas.contains(cleanItemBuffer[1])) {
          filteredAreas.add(cleanItemBuffer[1]);
        }
      }
    }
    showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
              title: Text(
                "Filter Entries By Area",
                style: dialogHeader,
              ),
              content: SingleChildScrollView(
                child: ListBody(
                    children: List<Widget>.generate(filteredAreas.length,
                        (int index) {
                  return ListTile(
                    onTap: () {
                      setState(() {
                        filter = "Area: ${filteredAreas[index]}";
                      });
                      Navigator.pop(context);
                    },
                    title: Text(filteredAreas[index],
                        style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        )),
                  );
                })),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('Cancel', style: dialogBody),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                )
              ]);
        });
  }

  void showJournalOptionsBottomSheet(
      BuildContext context,
      String caption,
      String location,
      LatLng latlng,
      Color color,
      String date,
      String note,
      String shape,
      Uint8List? photo,
      int id) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10.0),
      ),
      constraints: BoxConstraints(maxWidth: 500),
      builder: (BuildContext context) {
        return Container(
          constraints: BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            child: ListBody(
              children: [
                ListTile(
                  title: Text("Share",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.black)),
                  onTap: () {
                    Navigator.pop(context);
                    showShareOptionsBottomSheet(context, caption, location,
                        latlng, color, shape, date, note);
                  },
                ),
                ListTile(
                  title:
                      waypoints.isNotEmpty && waypoints.values.contains(latlng)
                          ? Text("Replace Waypoint",
                              style: GoogleFonts.quicksand(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black))
                          : Text("Add Waypoint",
                              style: GoogleFonts.quicksand(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black)),
                  onTap: () async {
                    Navigator.pop(context);
                    Navigator.pop(context);
                    await appendPolyline(latlng);
                  },
                ),
                ListTile(
                  title: photo != null
                      ? Text("Replace Photo",
                          style: GoogleFonts.quicksand(
                              fontWeight: FontWeight.w600, color: Colors.black))
                      : Text("Add Photo",
                          style: GoogleFonts.quicksand(
                              fontWeight: FontWeight.w600,
                              color: Colors.black)),
                  onTap: () async {
                    Navigator.pop(context);
                    Navigator.pop(context);
                    photoOnboarding(context, id, latlng);
                  },
                ),
                ListTile(
                  title: Text("Edit Caption/Note",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.black)),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                    showEditCaptionNoteDialog(
                        context, caption, note, latlng, id, color);
                  },
                ),
                ListTile(
                  title: Text("Edit Color",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.black)),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                    showEditColorDialog(context, id, color, latlng);
                  },
                ),
                ListTile(
                  title: Text("Edit Shape",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.black)),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                    showEditShapeDialog(context, id, color, latlng);
                  },
                ),
                ListTile(
                  title: Text("Delete Entry",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.red[800])),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                    showDeleteEntryWarning(context, id, latlng);
                  },
                ),
                ListTile(
                  title: Text("",
                      style: GoogleFonts.quicksand(
                          fontWeight: FontWeight.w600, color: Colors.black)),
                  onTap: () {},
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void showDeleteEntryWarning(BuildContext context, int id, LatLng latLng) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            backgroundColor: Colors.orange[800],
            title: Text("Delete Entry?", style: dialogHeader),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  Text("Are You Sure You Want To Delete This Entry?",
                      style: dialogBody),
                  Text(""),
                  Text("This Will Also Delete The Corresponding Pin",
                      style: dialogBody),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Cancel', style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
              TextButton(
                child: Text('OK', style: dialogBody),
                onPressed: () async {
                  Navigator.pop(context);
                  if (filter == "") {
                    await OdysseyDatabase.instance.deletePinDB(id);
                  } else {
                    await OdysseyDatabase.instance.deletePinbyLatLngDB(latLng);
                  }
                  await reenumerateState();
                },
              )
            ]);
      },
    );
  }

  void showEditCaptionNoteDialog(BuildContext context, String currentCaption,
      String currentNote, LatLng latlng, int id, Color color) {
    final TextEditingController captionTextController =
        TextEditingController(text: currentCaption);
    final TextEditingController noteTextController =
        TextEditingController(text: currentNote);

    final bool isLight = color.computeLuminance() > 0.5;
    final Color contentColor = isLight ? Colors.black : Colors.white;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            backgroundColor: color,
            title: Text('Edit Caption/Note',
                style: GoogleFonts.quicksand(
                    fontWeight: FontWeight.w700, color: contentColor)),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  Padding(
                      padding: EdgeInsets.all(5.0),
                      child: Text(
                        "Caption",
                        style: GoogleFonts.quicksand(
                            fontWeight: FontWeight.w600, color: contentColor),
                      )),
                  TextField(
                    controller: captionTextController,
                    autofocus: true,
                    decoration: InputDecoration(
                        fillColor: Colors.grey[300],
                        filled: true,
                        border: const OutlineInputBorder(),
                        hintText: currentCaption),
                  ),
                  SizedBox(height: 10),
                  Padding(
                      padding: EdgeInsets.all(5.0),
                      child: Text(
                        "Note",
                        style: GoogleFonts.quicksand(
                            fontWeight: FontWeight.w600, color: contentColor),
                      )),
                  SizedBox(
                      height: 100,
                      child: TextField(
                        controller: noteTextController,
                        autofocus: true,
                        keyboardType: TextInputType.multiline,
                        maxLines: 10,
                        //expands: true,
                        decoration: InputDecoration(
                            fillColor: Colors.grey[300],
                            filled: true,
                            border: const OutlineInputBorder(),
                            hintText: currentNote),
                      )),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Autofill',
                    style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.w700, color: contentColor)),
                onPressed: () async {
                  final String newCaption =
                      await autofillJournalEntry("caption", latlng, id);
                  final String newNote =
                      await autofillJournalEntry("note", latlng, id);
                  captionTextController.text = newCaption;
                  noteTextController.text = newNote;
                  // Update state and DB immediately for autofill
                  caption = newCaption;
                  note = newNote;
                  await OdysseyDatabase.instance
                      .updatePinsDB(id, caption, "caption");
                  await OdysseyDatabase.instance.updatePinsDB(id, note, "note");
                  //captionTextController.dispose();
                  //noteTextController.dispose();
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  await reenumerateState();
                },
              ),
              TextButton(
                child: Text('Cancel',
                    style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.w700, color: contentColor)),
                onPressed: () {
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  //captionTextController.dispose();
                  //noteTextController.dispose();
                },
              ),
              TextButton(
                child: Text('OK',
                    style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.w700, color: contentColor)),
                onPressed: () async {
                  caption = captionTextController.text;
                  note = noteTextController.text;
                  await OdysseyDatabase.instance
                      .updatePinsDB(id, caption, "caption");
                  await OdysseyDatabase.instance.updatePinsDB(id, note, "note");
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  await reenumerateState();
                },
              )
            ]);
      },
    ).whenComplete(() {
      noteTextController.dispose();
      captionTextController.dispose();
    });
  }

  void showEditColorDialog(
      BuildContext context, int id, Color initialColor, LatLng latLng) {
    Color tempPickerColor = initialColor; // Use a temporary variable for picker

    showDialog(
        context: context,
        builder: (BuildContext context) {
          final bool isLightMode =
              MediaQuery.of(context).platformBrightness == Brightness.light;
          final Color dialogBgColor = isLightMode
              ? lightMode.withValues(alpha: 1)
              : darkMode.withValues(alpha: 1);

          return AlertDialog(
              backgroundColor: dialogBgColor,
              title: Text('Select Color', style: dialogHeader),
              content: SingleChildScrollView(
                child: ColorPicker(
                  pickerColor: tempPickerColor,
                  onColorChanged: (value) {
                    tempPickerColor = value; // Update temporary color
                  },
                  pickerAreaHeightPercent: 0.75,
                  pickerAreaBorderRadius: BorderRadius.all(Radius.circular(5)),
                  labelTypes: const [],
                  displayThumbColor: true,
                  enableAlpha: false,
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('Cancel', style: dialogBody),
                  onPressed: () {
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  },
                ),
                TextButton(
                  child: Text('OK', style: dialogBody),
                  onPressed: () async {
                    pincolor = tempPickerColor; // Update global pincolor
                    colorToHex(pincolor); // Update global colorBuffer
                    await OdysseyDatabase.instance
                        .updatePinsDB(id, pincolor, "color");
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    await reenumerateState();
                  },
                )
              ]);
        });
  }

  List<Widget> makeJournalEntry(BuildContext context, String filters) {
    if (pins.isNotEmpty) {
      if (filters.contains("Today")) {
        setState(() {
          pins.removeWhere((item) => (item.pindate) != date);
          journal.removeRange(pins.length, journal.length);
        });
        return List<Widget>.generate(journal.length, (int index) {
          return journalEntry(
              pins[index].pincaption ?? "",
              pins[index].pincolor,
              pins[index].pinlocation,
              pins[index].pincoor,
              pins[index].pindate ?? "",
              pins[index].pinnote ?? "",
              pins[index].pinshape,
              pins[index].pinphoto,
              (index + 1));
        });
      } else if (filters.contains("Area: ")) {
        List filterBuffer = filters.split(": ");
        setState(() {
          pins.removeWhere(
              (item) => !(item.pinlocation.contains(filterBuffer[1])));
          journal.removeRange(pins.length, journal.length);
        });
        return List<Widget>.generate(journal.length, (int index) {
          return journalEntry(
              pins[index].pincaption ?? "",
              pins[index].pincolor,
              pins[index].pinlocation,
              pins[index].pincoor,
              pins[index].pindate ?? "",
              pins[index].pinnote ?? "",
              pins[index].pinshape,
              pins[index].pinphoto,
              (index + 1));
        });
      } else {
        return List<Widget>.generate(journal.length, (int index) {
          return journalEntry(
              pins[index].pincaption ?? "",
              pins[index].pincolor,
              pins[index].pinlocation,
              pins[index].pincoor,
              pins[index].pindate ?? "",
              pins[index].pinnote ?? "",
              pins[index].pinshape,
              pins[index].pinphoto,
              (index + 1));
        });
      }
    } else {
      final bool isLightMode =
          MediaQuery.of(context).platformBrightness == Brightness.light;
      final Color dialogBgColor = isLightMode
          ? lightMode.withValues(alpha: 1)
          : darkMode.withValues(alpha: 1);
      return List<Widget>.generate(1, (int index) {
        return journalEntry(
            "Get Started",
            dialogBgColor,
            "Add A Pin To Use Journal",
            LatLng(defaultCenterLat, defaultCenterLng),
            "",
            "",
            defaultPinShape,
            null,
            -1);
      });
    }
  }

  Future<void> reenumerateState() async {
    cleanBuffers();
    pinCounter = 0;
    pins.clear();
    waypoints.clear();
    setState(() {
      filter = "";
      statemarkers = {};
      statepolylines = {};
      journal = [];
    });
    await populateMapfromState(startup: false);
    cleanBuffers();
  }

  Future<void> appendFromCurrentLocation() async {
    try {
      final LatLng? location =
          await getCurrentLocation(context, accuracy: "high");
      if (location != null) {
        currentLocation = location;
        await appendMarker(currentLocation);
      } else {
        if (!mounted) return;
        simpleDialog(context, "No Location", "Unable to Determine Location",
            "Check your Connection or Settings.", "error");
      }
    } catch (e) {
      if (!mounted) return;
      simpleDialog(context, "No Location", "Unable to Determine Location",
          "Check your Connection or Settings.", "error");
    }
  }

  Future<LatLng?> getCurrentLocation(BuildContext context,
      {required String accuracy}) async {
    if (!await checkConnection(context)) {
      return null;
    }

    final prefix.Location location = prefix.Location();
    prefix.PermissionStatus permissionGranted;

    // Check and request service
    bool serviceEnabled = await location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await location.requestService();
      if (!serviceEnabled) {
        return null;
      }
    }

    permissionGranted = await location.hasPermission();
    if (permissionGranted == prefix.PermissionStatus.denied) {
      permissionGranted = await location.requestPermission();
      if (permissionGranted != prefix.PermissionStatus.granted) {
        return null;
      }
    }

    if (permissionGranted == prefix.PermissionStatus.deniedForever) {
      return null;
    }

    scaffoldMessengerKey.currentState
        ?.showSnackBar(const SnackBar(content: Text('Getting Location...')));

    try {
      switch (accuracy) {
        case "high":
          location.changeSettings(accuracy: prefix.LocationAccuracy.high);
          break;
        case "low":
          location.changeSettings(accuracy: prefix.LocationAccuracy.low);
          break;
        default:
          location.changeSettings(accuracy: prefix.LocationAccuracy.balanced);
      }
      final prefix.LocationData currentPosition =
          await location.getLocation().timeout(const Duration(seconds: 20));

      currentLocation = LatLng(
        currentPosition.latitude,
        currentPosition.longitude,
      );
      return currentLocation;
    } catch (e) {
      print(e);
      return null;
    }
  }

  void cameraToLocation() async {
    //We Want To Make Sure That You Can Actually See The Circle...
    Color strokeColor = Color(0x88000000);
    Color fillColor = Color(0x22000000);
    switch (mapType) {
      case MapType.normal:
        strokeColor;
        fillColor;
        break;
      case MapType.hybrid:
        strokeColor = Color(0xDDFFFFFF);
        fillColor = Color(0x66FFFFFF);
        break;
      case MapType.terrain:
        strokeColor;
        fillColor;
        break;
      case MapType.satellite:
        strokeColor = Color(0xDDFFFFFF);
        fillColor = Color(0x66FFFFFF);
        break;
      default:
        strokeColor;
        fillColor;
        break;
    }
    try {
      final LatLng? location =
          await getCurrentLocation(context, accuracy: "high");
      if (location == null) {
        if (!mounted) return;
        simpleDialog(context, "No Location", "Unable To Determine Location",
            "Check Your Connection Or Settings And Try Again", "error");
        return;
      }
      currentLocation = location;
      if (!mounted) return;
      setState(() {
        statecircles.add(Circle(
            circleId: CircleId("1"),
            center: currentLocation,
            radius: 2000,
            strokeWidth: 4,
            strokeColor: strokeColor,
            fillColor: fillColor));
      });
      mapController.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: currentLocation,
            bearing: 0,
            zoom: 12,
          ),
        ),
      );
      await Future<void>.delayed(Duration(seconds: 3));
      if (!mounted) return;
      setState(() {
        deleteCircle(1);
      });
    } catch (e) {
      if (!mounted) return;
      simpleDialog(context, "No Location", "Unable To Determine Location",
          "Check Your Connection Or Settings And Try Again", "error");
      print(e);
    }
  }

  Widget generateQRcode(final String caption, final String note,
      final LatLng latlng, final Color color, final String shape) {
    return Container(
      alignment: Alignment.center,
      width: 200.0,
      height: 200.0,
      child: QrImageView(
        //Update with possible URI Scheme later
        data:
            'odyssey://&latlng=${locationToString(latlng)}&caption=$caption&note=$note&color=${colorToString(color)}&shape=$shape',
        backgroundColor: Colors.white,
        version: QrVersions.auto,
        gapless: false,
        eyeStyle:
            const QrEyeStyle(color: Colors.black, eyeShape: QrEyeShape.square),
        dataModuleStyle: QrDataModuleStyle(
            color: Colors.black, dataModuleShape: QrDataModuleShape.square),
      ),
    );
  }

  void scanQRcode(BuildContext context) async {
    final bool isLight = pincolor.computeLuminance() > 0.5;
    final Color contentColor = isLight ? Colors.black : Colors.white;

    try {
      if (photo.supportsImageSource(ImageSource.camera)) {
        MobileScannerController scanController = MobileScannerController(
            detectionSpeed: DetectionSpeed.noDuplicates,
            torchEnabled: camFlashlight,
            autoZoom: camAutozoom);
        double cardwidth() {
          if (MediaQuery.of(context).size.width < 500) {
            return MediaQuery.of(context).size.width / 1.5;
          } else {
            return 300;
          }
        }

        showModalBottomSheet(
            context: context,
            enableDrag: true,
            isScrollControlled: true,
            useRootNavigator: true,
            builder: (BuildContext context) {
              return Column(
                  mainAxisSize: MainAxisSize.min,
                  // crossAxisAlignment: CrossAxisAlignment.center,
                  //mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(0, 15, 0, 0),
                      child: Text("Scan QR Code",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.quicksand(
                              fontWeight: FontWeight.w700,
                              fontSize: 20,
                              color: Colors.black)),
                    ),
                    Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                        child: Text(
                            "Open Odyssey On Another Device, Open A Journal Entry And Show QR Code",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.quicksand(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: Colors.black))),
                    SizedBox(
                        height: cardwidth(),
                        width: cardwidth(),
                        child: ClipRRect(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(32.0),
                              topRight: Radius.circular(32.0),
                              bottomRight: Radius.circular(32.0),
                              bottomLeft: Radius.circular(32.0),
                            ),
                            child: AspectRatio(
                                aspectRatio: 1,
                                child: MobileScanner(
                                    controller: scanController,
                                    errorBuilder: (context, error) {
                                      return Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(16.0),
                                          child: Text(
                                            'Camera Error: ${error.errorCode.name}\n${error.errorDetails?.message ?? ""}',
                                            textAlign: TextAlign.center,
                                            style: GoogleFonts.quicksand(
                                                fontSize: 13,
                                                color: Colors.red),
                                          ),
                                        ),
                                      );
                                    },
                                    fit: BoxFit.fill,
                                    onDetect: (capture) async {
                                      final List barcodes = capture.barcodes;
                                      for (final barcode in barcodes) {
                                        if ((barcode.rawValue)
                                            .toString()
                                            .startsWith("odyssey://")) {
                                          List<String> capturedValue =
                                              (barcode.rawValue.toString())
                                                  .split(RegExp(r'[&=]'));
                                          LatLng latLng = stringToLocation(
                                              capturedValue[capturedValue
                                                      .indexWhere((element) =>
                                                          element == "latlng") +
                                                  1]);
                                          String location =
                                              await reverseGeocoder(latLng);

                                          pincolor = Color(int.tryParse(
                                                  capturedValue[(capturedValue
                                                              .indexWhere(
                                                                  (element) =>
                                                                      element ==
                                                                      "color")) +
                                                          1]
                                                      .toString()) ??
                                              int.parse(defaultPinColor));
                                          if (!context.mounted) return;
                                          Navigator.pop(context);
                                          showDialog(
                                            context: context,
                                            builder: (BuildContext context) {
                                              return AlertDialog(
                                                  backgroundColor: pincolor,
                                                  title: Text(
                                                      'Add this Journal Entry?',
                                                      style:
                                                          GoogleFonts.quicksand(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              color:
                                                                  contentColor)),
                                                  content:
                                                      SingleChildScrollView(
                                                    child: ListBody(
                                                      children: [
                                                        SingleChildScrollView(
                                                          child: ListBody(
                                                            children: [
                                                              Text(
                                                                  capturedValue[
                                                                          capturedValue.indexWhere((element) => element == "caption") +
                                                                              1]
                                                                      .toString(),
                                                                  style: GoogleFonts.quicksand(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                      color:
                                                                          contentColor)),
                                                              const Text(""),
                                                              Text(location,
                                                                  style: GoogleFonts.quicksand(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                      color:
                                                                          contentColor)),
                                                              const Text(""),
                                                              Text(
                                                                  capturedValue[
                                                                          capturedValue.indexWhere((element) => element == "latlng") +
                                                                              1]
                                                                      .toString(),
                                                                  style: GoogleFonts.quicksand(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                      color:
                                                                          contentColor)),
                                                              const Text(""),
                                                              Text(
                                                                  capturedValue[
                                                                          capturedValue.indexWhere((element) => element == "note") +
                                                                              1]
                                                                      .toString(),
                                                                  style: GoogleFonts.quicksand(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                      color:
                                                                          contentColor)),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  actions: <Widget>[
                                                    TextButton(
                                                      child: Text('Cancel',
                                                          style: GoogleFonts
                                                              .quicksand(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  color:
                                                                      contentColor)),
                                                      onPressed: () {
                                                        if (pins.isNotEmpty) {
                                                          pincolor = pins
                                                              .last.pincolor;
                                                        } else {
                                                          pincolor = Color(
                                                              int.parse(
                                                                  defaultPinColor));
                                                        }
                                                        Navigator.of(context)
                                                            .pop();
                                                      },
                                                    ),
                                                    TextButton(
                                                      child: Text('OK',
                                                          style: GoogleFonts
                                                              .quicksand(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  color:
                                                                      contentColor)),
                                                      onPressed: () {
                                                        Navigator.pop(context);
                                                        caption = capturedValue[
                                                                capturedValue.indexWhere((element) =>
                                                                        element ==
                                                                        "caption") +
                                                                    1]
                                                            .toString();
                                                        note = capturedValue[
                                                                capturedValue.indexWhere((element) =>
                                                                        element ==
                                                                        "note") +
                                                                    1]
                                                            .toString();
                                                        shape = capturedValue[
                                                                capturedValue.indexWhere((element) =>
                                                                        element ==
                                                                        "shape") +
                                                                    1]
                                                            .toString();
                                                        colorToHex(Color(int.tryParse(
                                                                capturedValue[
                                                                    (capturedValue.indexWhere((element) =>
                                                                            element ==
                                                                            "color")) +
                                                                        1]) ??
                                                            int.parse(
                                                                defaultPinColor)));
                                                        appendMarker(stringToLocation(capturedValue[
                                                            capturedValue.indexWhere(
                                                                    (element) =>
                                                                        element ==
                                                                        "latlng") +
                                                                1]));
                                                        scaffoldMessengerKey
                                                            .currentState
                                                            ?.showSnackBar(
                                                                const SnackBar(
                                                                    content: Text(
                                                                        'Added Journal Entry.')));
                                                      },
                                                    )
                                                  ]);
                                            },
                                          );
                                        }
                                      }
                                    })))),
                    SizedBox(height: 25)
                  ]);
            }).whenComplete(() {
          scanController.dispose();
        });
      } else {
        simpleDialog(context, "Unable To Use Camera",
            "Check Your Settings And Try Again", "", "error");
      }
    } catch (e) {
      simpleDialog(context, "Unable To Use Camera",
          "Check Your Settings And Try Again", "", "error");
    }
  }

  Future<void> deleteLastMarker() async {
    if (pins.isNotEmpty && statemarkers.isNotEmpty) {
      Marker lastmarker = statemarkers.firstWhere((marker) =>
          marker.markerId.value == (statemarkers.length).toString());
      pins.removeLast();
      journal.removeLast();
      if (kIsWeb) {
        await OdysseyDatabaseWeb.instance.deletePinDB(pinCounter);
      } else {
        await OdysseyDatabase.instance.deletePinDB(pinCounter);
      }
      pinCounter--;
      setState(() {
        statemarkers.removeWhere((value) => value == lastmarker);
        if (waypoints.values.contains(lastmarker.position)) {
          waypoints.removeWhere((key, value) => value == lastmarker.position);
          statepolylines.clear();
          statepolylines.add(Polyline(
              polylineId: PolylineId(waypointCounter.toString()),
              points: (waypoints.values.toList()),
              width: 5,
              color: Color(int.parse(
                  routeColors[Random().nextInt(routeColors.length - 1)]
                      .toString()))));
        }
      });
    }
  }

  void colorPicker(BuildContext context) {
    showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
              title: Text('Select Color', style: dialogHeader),
              content: SingleChildScrollView(
                child: ColorPicker(
                  pickerColor: pickerColor,
                  onColorChanged: (value) {
                    setState(() {
                      pickerColor = value;
                    });
                  },
                  pickerAreaHeightPercent: 0.75,
                  pickerAreaBorderRadius: BorderRadius.all(Radius.circular(5)),
                  labelTypes: const [],
                  displayThumbColor: true,
                  enableAlpha: false,
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text('Shape', style: dialogBody),
                  onPressed: () {
                    setState(() {
                      currentColor = pickerColor;
                      pincolor = currentColor;
                    });
                    colorToHex(pincolor);
                    Navigator.of(context).pop();
                    shapeDialog(context);
                  },
                ),
                TextButton(
                  child: Text('Cancel', style: dialogBody),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                TextButton(
                  child: Text('OK', style: dialogBody),
                  onPressed: () {
                    setState(() => currentColor = pickerColor);
                    setState(() => pincolor = currentColor);
                    colorToHex(pincolor);
                    Navigator.of(context).pop();
                  },
                )
              ]);
        });
  }

  void captionNoteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            title: Text('Enter Caption/Note', style: dialogHeader),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  Padding(
                      padding: EdgeInsets.all(5.0),
                      child: Text(
                        "Caption",
                        style: dialogBody,
                      )),
                  TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                          fillColor: Colors.grey[300],
                          filled: true,
                          border: const OutlineInputBorder(),
                          hintText: "Caption"),
                      onChanged: (value) {
                        setState(() {
                          captionBuffer = value;
                        });
                      }),
                  SizedBox(height: 10),
                  Padding(
                      padding: EdgeInsets.all(5.0),
                      child: Text(
                        "Note",
                        style: dialogBody,
                      )),
                  SizedBox(
                      height: 100,
                      child: TextField(
                          autofocus: true,
                          keyboardType: TextInputType.multiline,
                          maxLines: 10,
                          //expands: true,
                          decoration: InputDecoration(
                              fillColor: Colors.grey[300],
                              filled: true,
                              border: const OutlineInputBorder(),
                              hintText: "Note"),
                          onChanged: (value) {
                            setState(() {
                              noteBuffer = value;
                            });
                          })),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Cancel', style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
              TextButton(
                child: Text('OK', style: dialogBody),
                onPressed: () {
                  setState(() {
                    if (captionBuffer.isEmpty) {
                      captionBuffer = "";
                    }
                    if (noteBuffer.isEmpty) {
                      noteBuffer = "";
                    }
                    caption = captionBuffer;
                    note = noteBuffer;
                    captionBuffer = "";
                    noteBuffer = "";
                    Navigator.pop(context);
                  });
                },
              )
            ]);
      },
    );
  }

  void addressDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            title: Text('Enter an Address', style: dialogHeader),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                          fillColor: Colors.grey[300],
                          filled: true,
                          border: const OutlineInputBorder(),
                          hintText: "Full Address"),
                      onChanged: (value) {
                        setState(() {
                          addressBuffer = value;
                        });
                      }),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Coordinates', style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                  coorDialog(context);
                },
              ),
              TextButton(
                child: Text('Cancel', style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
              TextButton(
                child: Text('OK', style: dialogBody),
                onPressed: () {
                  setState(() {
                    if (addressBuffer.isEmpty) {
                      addressBuffer = " ";
                    }
                    geocoder(addressBuffer);
                    addressBuffer = "";
                    Navigator.pop(context);
                  });
                },
              )
            ]);
      },
    );
  }

  void coorDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            title: Text('Enter Coordinates', style: dialogHeader),
            content: SingleChildScrollView(
              child: ListBody(
                children: [
                  TextField(
                      autofocus: true,
                      keyboardType: TextInputType.numberWithOptions(),
                      decoration: InputDecoration(
                          fillColor: Colors.grey[300],
                          filled: true,
                          border: const OutlineInputBorder(),
                          hintText: "Latitude, Longitude"),
                      onChanged: (value) {
                        setState(() {
                          addressBuffer = value;
                        });
                      }),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Address', style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                  addressDialog(context);
                },
              ),
              TextButton(
                child: Text('Cancel', style: dialogBody),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
              TextButton(
                child: Text('OK', style: dialogBody),
                onPressed: () async {
                  if (await reverseGeocoder(stringToLocation(addressBuffer)) ==
                      "Location N/A") {
                    if (!context.mounted) return;
                    simpleDialog(
                        context,
                        "Coordinates Invalid",
                        "The coordinates you entered couldn't be used, check and try again.",
                        "",
                        "error");
                  } else {
                    if (!context.mounted) return;
                    setState(() {
                      if (addressBuffer.isEmpty) {
                        addressBuffer = " ";
                      }
                      appendMarker(stringToLocation(addressBuffer));
                      addressBuffer = "";
                      Navigator.pop(context);
                    });
                  }
                },
              )
            ]);
      },
    );
  }

  void mapMade(GoogleMapController controller) async {
    checkConnection(context);
    mapController = controller;
    await populateMapfromState(startup: true);
    if (onboarding == 1) {
      if (!mounted) return;
      onboardDialog(context);
      print("Onboarding...");
    } else {
      print("No Onboarding...");
    }
    //This is only for Pre-Release Versions, This doesn't apply for release versions.
    if (release == "Pre-Release") {
      scaffoldMessengerKey.currentState?.showSnackBar(SnackBar(
          content: const Text('Pre-Release Version.'),
          duration: const Duration(milliseconds: 3000),
          backgroundColor: Colors.red[800],
          action: SnackBarAction(
              label: 'More Info',
              textColor: Colors.white,
              onPressed: () {
                if (!context.mounted) return;
                simpleDialog(
                    context,
                    "Pre-Release Version",
                    "Confidential and Proprietary, Please Don't Share Information or Screenshots",
                    "Please Report any Bugs and Crashes, Take note of what you were doing when they occurred.",
                    "error");
              })));
    }
  }

  Future<void> presentNearBy() async {
    try {
      if (await getCurrentLocation(context, accuracy: "high") != null) {
        final categories = [
          "Accounting",
          "Airport",
          "Amusement Park",
          "Aquarium",
          "Art Gallery",
          "ATM",
          "Bakery",
          "Bank",
          "Bar",
          "Beauty Salon",
          "Bicycle Store",
          "Book Store",
          "Bowling Alley",
          "Bus Station",
          "Cafe",
          "Campground",
          "Car Dealer",
          "Car Rental",
          "Car Repair",
          "Car Wash",
          "Casino",
          "Cemetery",
          "Church",
          "City Hall",
          "Clothing Store",
          "Convenience Store",
          "Courthouse",
          "Dentist",
          "Department Store",
          "Doctor",
          "Drugstore",
          "Electrician",
          "Electronics Store",
          "Embassy",
          "Fire Station",
          "Florist",
          "Funeral Home",
          "Furniture Store",
          "Gas Station",
          "Gym",
          "Hair Care",
          "Hardware Store",
          "Hindu Temple",
          "Home Goods Store",
          "Hospital",
          "Insurance Agency",
          "Jewelry Store",
          "Laundry",
          "Lawyer",
          "Library",
          "Light Rail Station",
          "Liquor Store",
          "Local Government Office",
          "Locksmith",
          "Lodging",
          "Meal Delivery",
          "Meal Takeaway",
          "Mosque",
          "Movie Rental",
          "Movie Theater",
          "Moving Company",
          "Museum",
          "Night Club",
          "Painter",
          "Park",
          "Parking",
          "Pet Store",
          "Pharmacy",
          "Physiotherapist",
          "Plumber",
          "Police",
          "Post Office",
          "Primary School",
          "Real Estate Agency",
          "Restaurant",
          "Roofing Contractor",
          "RV Park",
          "School",
          "Secondary School",
          "Shoe Store",
          "Shopping Mall",
          "Spa",
          "Stadium",
          "Storage",
          "Store",
          "Subway Station",
          "Supermarket",
          "Synagogue",
          "Taxi Stand",
          "Tourist Attraction",
          "Train Station",
          "Transit Station",
          "Travel Agency",
          "University",
          "Veterinary Care",
          "Zoo",
        ];
        if (!mounted) return;
        final placeskey = places.GoogleMapsPlaces(apiKey: apikey);
        places.PlacesSearchResponse response;
        showModalBottomSheet(
            context: context,
            constraints: const BoxConstraints(maxWidth: 750),
            builder: (BuildContext context) {
              return StatefulBuilder(
                  builder: (BuildContext context, StateSetter setState) {
                return Center(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 15, child: Text("")),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 50),
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.all(5.0),
                        shrinkWrap: true,
                        children: List<Widget>.generate(categories.length,
                            (int index) {
                          return Wrap(children: [
                            const SizedBox(width: 3.5, child: Text("")),
                            ChoiceChip(
                                label: Text(categories[index],
                                    style: GoogleFonts.quicksand(
                                        fontWeight: FontWeight.w700)),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 5, horizontal: 10),
                                backgroundColor: Colors.grey[500],
                                labelStyle: const TextStyle(
                                    fontSize: 16, color: Colors.white),
                                selectedColor:
                                    MediaQuery.of(context).platformBrightness ==
                                            Brightness.light
                                        ? lightMode.withValues(alpha: 1)
                                        : darkMode.withValues(alpha: 1),
                                selected: catselection == index,
                                onSelected: (bool selected) async {
                                  setState(() {
                                    catselection = selected ? index : null;
                                    nearbyresults.clear();
                                  });
                                  if (!selected) return;
                                  try {
                                    response =
                                        await placeskey.searchNearbyWithRadius(
                                            places.Location(
                                                lat: currentLocation.latitude,
                                                lng: currentLocation.longitude),
                                            5000,
                                            type: ((categories[index])
                                                    .toLowerCase())
                                                .replaceAll(" ", "_"));
                                    if (!context.mounted) return;
                                    setState(() {
                                      if (response.results.isNotEmpty) {
                                        for (int i = 0;
                                            i < response.results.length;
                                            i++) {
                                          nearbyresults.add(NearByData(
                                              name: response.results[i].name,
                                              category: categories[index],
                                              rating: response.results[i].rating ??
                                                  0,
                                              coor: LatLng(
                                                  response.results[i].geometry?.location.lat ??
                                                      0,
                                                  response.results[i].geometry
                                                          ?.location.lng ??
                                                      0),
                                              distance: latLngDifferenceToKmMiles(
                                                  inputOne: LatLng(
                                                      currentLocation.latitude,
                                                      currentLocation
                                                          .longitude),
                                                  inputTwo: LatLng(
                                                      response
                                                              .results[i]
                                                              .geometry
                                                              ?.location
                                                              .lat ??
                                                          0,
                                                      response.results[i].geometry?.location.lng ?? 0)),
                                              id: i,
                                              price: priceToString(response.results[i].priceLevel),
                                              photoRef: response.results[i].photos.isNotEmpty ? response.results[i].photos.first.toJson()["photo_reference"] : "",
                                              state: true));
                                        }
                                      }
                                    });
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    simpleDialog(
                                        context,
                                        "An Error Occurred",
                                        "Check your Connection or Settings.",
                                        "",
                                        "error");
                                  }
                                })
                          ]);
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Expanded(
                        child: ListView(
                      scrollDirection: Axis.vertical,
                      padding: const EdgeInsets.all(2.0),
                      shrinkWrap: true,
                      children: catselection != null
                          ? nearbyresults.isNotEmpty
                              ? List<Widget>.generate(nearbyresults.length,
                                  (int index) {
                                  return ListTile(
                                    title: Text(nearbyresults[index].name,
                                        style: GoogleFonts.quicksand(
                                            fontWeight: FontWeight.w700)),
                                    subtitle: Text(
                                        "Rating: ${nearbyresults[index].rating.toString()}/5, Distance: ${(nearbyresults[index].distance)[0]} km Away, ${(nearbyresults[index].distance)[1]} Miles Away",
                                        style: GoogleFonts.quicksand(
                                            fontWeight: FontWeight.w700)),
                                    onTap: () async {
                                      if (nearbyresults[index].state) {
                                        mapController.animateCamera(
                                          CameraUpdate.newCameraPosition(
                                            CameraPosition(
                                              target: nearbyresults[index].coor,
                                              zoom: 14,
                                            ),
                                          ),
                                        );
                                        Uint8List? bytes;
                                        if (nearbyresults[index].photoRef !=
                                            "") {
                                          bytes =
                                              await googlePlacePhotoReftoBytes(
                                                  nearbyresults[index]
                                                          .photoRef ??
                                                      "");
                                        }
                                        String location = await reverseGeocoder(
                                            nearbyresults[index].coor);
                                        if (!context.mounted) return;
                                        nearbyDialog(
                                            context,
                                            nearbyresults[index].name,
                                            location,
                                            nearbyresults[index].coor,
                                            nearbyresults[index]
                                                .rating
                                                .toString(),
                                            nearbyresults[index].price ?? '',
                                            bytes);
                                      } else {
                                        null;
                                      }
                                    },
                                    trailing: nearbyresults[index].state
                                        ? IconButton(
                                            icon: const Icon(Icons.add),
                                            onPressed: () {
                                              caption =
                                                  nearbyresults[index].name;
                                              note =
                                                  "Rating: ${nearbyresults[index].rating}/5, Price: ${nearbyresults[index].price}";
                                              appendMarker(
                                                  nearbyresults[index].coor);
                                              setState(() =>
                                                  nearbyresults[index].state =
                                                      false);
                                              nearbyresults[index].state =
                                                  false;
                                              scaffoldMessengerKey.currentState
                                                  ?.showSnackBar(const SnackBar(
                                                      content: Text(
                                                          'Added Journal Entry.')));
                                            })
                                        : IconButton(
                                            icon: const Icon(Icons.check),
                                            onPressed: () {},
                                          ),
                                  );
                                })
                              : List<Widget>.generate(1, (int index) {
                                  return ListTile(
                                      title: Text("No Results",
                                          style: GoogleFonts.quicksand(
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF3B3B3B))),
                                      subtitle: Text(
                                          "Try Another Category Or Another Location",
                                          style: GoogleFonts.quicksand(
                                              fontWeight: FontWeight.w700)));
                                })
                          : List<Widget>.generate(1, (int index) {
                              return ListTile(
                                  title: Text("Pick A Category",
                                      style: GoogleFonts.quicksand(
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF3B3B3B))),
                                  subtitle: Text(
                                      "Using Near By, You Can See Places Of Interest Near You",
                                      style: GoogleFonts.quicksand(
                                          fontWeight: FontWeight.w700)));
                            }),
                    ))
                  ],
                ));
              });
            }).whenComplete(() {
          placeskey.dispose();
        });
      } else {
        if (!mounted) return;
        simpleDialog(context, "No Location", "Unable To Determine Location",
            "Check Your Connection Or Settings And Try Again", "error");
      }
    } catch (e) {
      if (!mounted) return;
      simpleDialog(context, "No Location", "Unable To Determine Location",
          "Check Your Connection Or Settings And Try Again", "error");
    }
  }

  Future<void> photoOnboarding(
      BuildContext context, int id, LatLng latLng) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
            backgroundColor:
                MediaQuery.of(context).platformBrightness == Brightness.light
                    ? lightMode.withValues(alpha: 1)
                    : darkMode.withValues(alpha: 1),
            title: Text('Choose Provider', style: dialogHeader),
            content: SingleChildScrollView(
                child: ListBody(children: <Widget>[
              SimpleDialogOption(
                onPressed: () async {
                  Navigator.pop(context);
                  try {
                    late final Uint8List selectedPhotoToData;
                    final XFile? selectedPhoto =
                        await photo.pickImage(source: ImageSource.gallery);
                    if (selectedPhoto != null) {
                      selectedPhotoToData = await selectedPhoto.readAsBytes();
                      await OdysseyDatabase.instance
                          .updatePinsDB(id, selectedPhotoToData, "photo");
                      await reenumerateState();
                    }
                  } catch (e) {
                    if (!context.mounted) return;
                    simpleDialog(context, "Unable To Retrieve Photos",
                        "Check Your Settings And Try Again", "", "error");
                  }
                },
                child: Text('System Photos', style: dialogBody),
              ),
              SimpleDialogOption(
                onPressed: () async {
                  Navigator.pop(context);
                  try {
                    late final Uint8List selectedPhotoToData;
                    final XFile? selectedPhoto =
                        await photo.pickImage(source: ImageSource.camera);
                    if (selectedPhoto != null) {
                      selectedPhotoToData = await selectedPhoto.readAsBytes();
                      await OdysseyDatabase.instance
                          .updatePinsDB(id, selectedPhotoToData, "photo");
                      await reenumerateState();
                    }
                  } catch (e) {
                    if (!context.mounted) return;
                    simpleDialog(context, "Unable To Use Camera",
                        "Check Your Settings And Try Again", "", "error");
                  }
                },
                child: Text('System Camera', style: dialogBody),
              ),
            ])),
            actions: <Widget>[
              TextButton(
                child: Text('Cancel', style: dialogBody),
                onPressed: () {
                  Navigator.pop(context);
                },
              )
            ]);
      },
    );
  }

  //UI of Main Page
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    //Thanks to iPhone Duo we have to now detect the left and right side sigh
    final padding = MediaQuery.paddingOf(context);
    final double leftInset = padding.left;
    final double rightInset = padding.right;
    Widget actionMenu() => PopupMenuButton<int>(
        tooltip: "Show Pin Menu",
        itemBuilder: (context) => [
              PopupMenuItem(
                  value: 1,
                  child: Text(
                    "Set Color/Shape",
                    style: GoogleFonts.quicksand(fontWeight: FontWeight.w700),
                  ),
                  onTap: () {
                    colorPicker(context);
                  }),
              PopupMenuItem(
                value: 2,
                child: Text(
                  "Set Caption/Note",
                  style: GoogleFonts.quicksand(fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  captionNoteDialog(context);
                },
              ),
              const PopupMenuDivider(height: 20),
              PopupMenuItem(
                  value: 3,
                  child: Text(
                    "Pin From Address",
                    style: GoogleFonts.quicksand(fontWeight: FontWeight.w700),
                  ),
                  onTap: () {
                    addressDialog(context);
                  }),
              PopupMenuItem(
                  value: 4,
                  child: Text(
                    "Pin My Location",
                    style: GoogleFonts.quicksand(fontWeight: FontWeight.w700),
                  ),
                  onTap: () {
                    appendFromCurrentLocation();
                  }),
              if ((!kIsWeb))
                PopupMenuItem(
                    value: 5,
                    child: Text(
                      "Scan QR Code",
                      style: GoogleFonts.quicksand(fontWeight: FontWeight.w700),
                    ),
                    onTap: () {
                      scanQRcode(context);
                    }),
              const PopupMenuDivider(height: 20),
              PopupMenuItem(
                value: 6,
                onTap: deleteLastMarker,
                child: Text(
                  "Delete Last Pin",
                  style: GoogleFonts.quicksand(
                      fontWeight: FontWeight.w700, color: Colors.red),
                ),
              ),
              const PopupMenuDivider(height: 20),
              PopupMenuItem(
                value: 7,
                child: Text(
                  "Settings",
                  style: GoogleFonts.quicksand(fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.of(context, rootNavigator: true).pushNamed(
                      "/settings",
                      arguments: {'onUpdate': reenumerateState});
                  Navigator.of(context).reassemble();
                },
              ),
            ],
        icon: Container(
          height: double.infinity,
          width: double.infinity,
          decoration: ShapeDecoration(
              color:
                  MediaQuery.of(context).platformBrightness == Brightness.light
                      ? lightMode.withValues(alpha: 1)
                      : darkMode.withValues(alpha: 1),
              shadows: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, 3), // changes position of shadow
                ),
              ],
              shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(20)))),
          child: const Icon(Icons.push_pin, color: Colors.white),
        ));

    return ScaffoldMessenger(
        key: scaffoldMessengerKey,
        child: Scaffold(
          appBar: AppBar(
            leading: Builder(builder: (BuildContext context) {
              return IconButton(
                icon: const Icon(Icons.menu),
                enableFeedback: true,
                tooltip: "Open Journal",
                onPressed: () {
                  Scaffold.of(context).openDrawer();
                },
              );
            }),
            title: Text(sku,
                style: GoogleFonts.quicksand(fontWeight: FontWeight.w700)),
          ),
          drawer: Drawer(
            child: ListView(
              padding:
                  EdgeInsets.only(top: MediaQuery.of(context).viewPadding.top),
              children: [
                SizedBox(
                    //140.0 if header cuts off on Android
                    child: ListTile(
                  title: Text(
                    "Journal",
                    style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                        color: Colors.white),
                  ),
                  trailing: SizedBox(
                      width: 100,
                      child: Row(children: [
                        SizedBox(width: 52),
                        IconButton(
                          icon: Icon(Icons.more_horiz),
                          color: Colors.white,
                          onPressed: () {
                            showModalBottomSheet(
                                context: context,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                constraints: BoxConstraints(maxWidth: 500),
                                builder: (BuildContext context) {
                                  return Container(
                                      constraints:
                                          BoxConstraints(maxWidth: 500),
                                      child: SingleChildScrollView(
                                          child: ListBody(children: <Widget>[
                                        ListTile(
                                          title: Text("Refresh Data",
                                              style: GoogleFonts.quicksand(
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.black)),
                                          onTap: () {
                                            reenumerateState();
                                            Navigator.pop(context);
                                          },
                                        ),
                                        ListTile(
                                          title: filter.contains("Area: ")
                                              ? Text(
                                                  "Show All Entries",
                                                  style: GoogleFonts.quicksand(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Colors.black),
                                                )
                                              : Text(
                                                  "Filter Entries By Area",
                                                  style: GoogleFonts.quicksand(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Colors.black),
                                                ),
                                          onTap: () {
                                            if (filter.contains("Area: ")) {
                                              Navigator.pop(context);
                                              reenumerateState();
                                            } else {
                                              Navigator.pop(context);
                                              filterEntriesByArea(context);
                                            }
                                          },
                                        ),
                                        ListTile(
                                          title: filter.contains("Today")
                                              ? Text(
                                                  "Show All Entries",
                                                  style: GoogleFonts.quicksand(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Colors.black),
                                                )
                                              : Text(
                                                  "Show Only Today's Entries",
                                                  style: GoogleFonts.quicksand(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Colors.black),
                                                ),
                                          onTap: () {
                                            Navigator.of(context).pop();
                                            setState(() {
                                              if (filter == "") {
                                                filter = "Today";
                                              } else if (filter
                                                  .contains("Area: ")) {
                                                //reenumerateState();
                                                simpleDialog(
                                                    context,
                                                    "Unable To Apply Filter",
                                                    "Unable To Apply Filter When Another Filter Is Applied.",
                                                    "Please Clear Filter And Try Again.",
                                                    "error");
                                              } else {
                                                filter = "";
                                                reenumerateState();
                                              }
                                            });
                                          },
                                        ),
                                        ListTile(
                                          title: Text("",
                                              style: GoogleFonts.quicksand(
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.black)),
                                          onTap: () {},
                                        ),
                                      ])));
                                });
                          },
                        )
                      ])),
                )),
                Column(
                  children: makeJournalEntry(context, filter),
                )
              ],
            ),
          ),
          body: Stack(children: <Widget>[
            GoogleMap(
              mapToolbarEnabled: false,
              polylines: statepolylines,
              onMapCreated: mapMade,
              compassEnabled: false,
              zoomControlsEnabled: false,
              onCameraMove: (CameraPosition cp) {
                center = cp.target;
                bearing = cp.bearing;
              },
              myLocationButtonEnabled: false,
              padding:
                  const EdgeInsets.only(bottom: 0, top: 0, right: 0, left: 0),
              mapType: mapType,
              initialCameraPosition: CameraPosition(
                target: center,
                zoom: mapZoom,
              ),
              circles: statecircles,
              onTap: (LatLng latLng) {
                appendMarker(latLng);
              },
              onLongPress: (LatLng latlng) async {
                LatLng lastPin() {
                  if (statemarkers.isEmpty == true) {
                    return latlng;
                  } else {
                    return statemarkers.last.position;
                  }
                }

                mapController.animateCamera(
                  CameraUpdate.newCameraPosition(
                    CameraPosition(
                      target: lastPin(),
                      zoom: await mapController.getZoomLevel(),
                    ),
                  ),
                );
              },
              markers: statemarkers,
            ),
            Positioned(
                child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                        padding: EdgeInsets.fromLTRB(
                            16.0 + leftInset, 16.0, 16.0 + rightInset, 16.0),
                        child: Wrap(
                          direction: Axis.vertical,
                          spacing: 6,
                          children: [
                            Container(
                              decoration: ShapeDecoration(
                                shadows: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    spreadRadius: 2.5,
                                    blurRadius: 10,
                                    offset: const Offset(
                                        0, 3), // changes position of shadow
                                  ),
                                ],
                                color:
                                    MediaQuery.of(context).platformBrightness ==
                                            Brightness.light
                                        ? lightMode.withValues(alpha: 1)
                                        : darkMode.withValues(alpha: 1),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6)),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.my_location_outlined),
                                color: Colors.white,
                                enableFeedback: true,
                                onPressed: cameraToLocation,
                              ),
                            ),
                            Container(
                              decoration: ShapeDecoration(
                                shadows: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    spreadRadius: 2.5,
                                    blurRadius: 10,
                                    offset: const Offset(
                                        0, 3), // changes position of shadow
                                  ),
                                ],
                                color:
                                    MediaQuery.of(context).platformBrightness ==
                                            Brightness.light
                                        ? lightMode.withValues(alpha: 1)
                                        : darkMode.withValues(alpha: 1),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6)),
                              ),
                              child: IconButton(
                                  icon: const Icon(Icons.radar),
                                  color: Colors.white,
                                  enableFeedback: true,
                                  onPressed: () async {
                                    presentNearBy();
                                  }),
                            ),
                          ],
                        )))),
            Positioned(
                child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        16.0 + leftInset, 16.0, 16.0 + rightInset, 16.0),
                    child: Align(
                        alignment: Alignment.topRight,
                        child: Wrap(
                          direction: Axis.vertical,
                          spacing: 1,
                          children: [
                            Container(
                              decoration: ShapeDecoration(
                                shadows: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    spreadRadius: 2.5,
                                    blurRadius: 10,
                                    offset: const Offset(
                                        0, 3), // changes position of shadow
                                  ),
                                ],
                                color:
                                    MediaQuery.of(context).platformBrightness ==
                                            Brightness.light
                                        ? lightMode.withValues(alpha: 1)
                                        : darkMode.withValues(alpha: 1),
                                shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(10),
                                        bottom: Radius.circular(0))),
                              ),
                              child: IconButton(
                                  icon: const Icon(Icons.add),
                                  color: Colors.white,
                                  enableFeedback: true,
                                  onPressed: () async {
                                    double currentZoomLevel =
                                        await mapController.getZoomLevel();
                                    currentZoomLevel = currentZoomLevel + 2;
                                    await mapController.animateCamera(
                                      CameraUpdate.newCameraPosition(
                                        CameraPosition(
                                          target: center,
                                          bearing: bearing,
                                          zoom: currentZoomLevel,
                                        ),
                                      ),
                                    );
                                    mapZoom =
                                        await mapController.getZoomLevel();
                                    await OdysseyDatabase.instance
                                        .updatePrefsDB(
                                            mapZoom, bearing, mapType);
                                  }),
                            ),
                            Container(
                              decoration: ShapeDecoration(
                                shadows: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    spreadRadius: 2.5,
                                    blurRadius: 10,
                                    offset: const Offset(
                                        0, 3), // changes position of shadow
                                  ),
                                ],
                                color:
                                    MediaQuery.of(context).platformBrightness ==
                                            Brightness.light
                                        ? lightMode.withValues(alpha: 1)
                                        : darkMode.withValues(alpha: 1),
                                shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(0),
                                        bottom: Radius.circular(10))),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.remove),
                                color: Colors.white,
                                enableFeedback: true,
                                onPressed: () async {
                                  double currentZoomLevel =
                                      await mapController.getZoomLevel();
                                  currentZoomLevel = currentZoomLevel - 2;
                                  await mapController.animateCamera(
                                    CameraUpdate.newCameraPosition(
                                      CameraPosition(
                                        target: center,
                                        bearing: bearing,
                                        zoom: currentZoomLevel,
                                      ),
                                    ),
                                  );
                                  mapZoom = await mapController.getZoomLevel();
                                  await OdysseyDatabase.instance
                                      .updatePrefsDB(mapZoom, bearing, mapType);
                                },
                              ),
                            ),
                          ],
                        )))),
          ]),
          floatingActionButton: Stack(children: <Widget>[
            Align(
                alignment: Alignment.bottomRight,
                child:
                    SizedBox(height: 85.0, width: 85.0, child: actionMenu())),
          ]),
        ));
  }
}

class DebugPage extends StatefulWidget {
  const DebugPage({super.key});
  @override
  State<DebugPage> createState() => DebugPageState();
}

class DebugPageState extends State<DebugPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor:
            MediaQuery.of(context).platformBrightness == Brightness.light
                ? lightMode.withValues(alpha: 1)
                : darkMode.withValues(alpha: 1),
        appBar: AppBar(
          title: Text("", style: GoogleFonts.quicksand(color: Colors.white)),
        ),
        body: SingleChildScrollView(
            child: Column(children: [
          Card(
              child: Column(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                ListTile(
                    leading: Icon(Icons.key),
                    title: Text("View Current API Keys",
                        style: GoogleFonts.quicksand(color: Colors.black)),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (BuildContext context) {
                          return AlertDialog(
                              title:
                                  Text("Current API Keys", style: dialogHeader),
                              content: SingleChildScrollView(
                                child: ListBody(
                                  children: <Widget>[
                                    Text("Google Maps Key: $apikey \n",
                                        style: dialogBody),
                                  ],
                                ),
                              ),
                              actions: <Widget>[
                                TextButton(
                                  child: Text('OK', style: dialogBody),
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                  },
                                )
                              ]);
                        },
                      );
                    }),
              ])),
          Card(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.radio_button_checked),
                title: Text("Test Function",
                    style: GoogleFonts.quicksand(color: Colors.black)),
                onTap: () => setState(() {
                  //OdysseyDatabaseWeb.instance.updatePinsDB(1, "test", "note");
                }),
              ),
            ],
          )),
          Card(
              child: Column(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                ListTile(
                  leading: Icon(Icons.delete_forever),
                  title: Text("Reset DB (Will Crash!)",
                      style: GoogleFonts.quicksand(color: Colors.red)),
                  onTap: () => OdysseyDatabase.instance.resetDB(),
                ),
              ])),
        ])));
  }
}
