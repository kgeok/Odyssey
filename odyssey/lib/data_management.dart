// ignore_for_file: avoid_print
import 'package:flutter/foundation.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:path/path.dart';
import 'package:odyssey/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';

/* These are the default value we use for settings
These will also be the values to fall back on in case DB can't be loaded
They will also be loaded into DB on init */

//Center of the USA is used for default value
double defaultCenterLat = 41.850033;
double defaultCenterLng = -87.6500523;
MapType defaultMapType = MapType.normal;
String defaultPinShape = 'circle';
double defaultBearing = 0;
String defaultPinColor = '0xffff0000';
double defaultMapZoom = 4.0;
String pathBuffer = "";
final hexColorRegexFull =
    RegExp(r'^0x[fF]{2}[a-fA-F0-9]{6}$'); //Full Flutter 8-digit HEX
final hexColorRegexWeb = RegExp(r'^#?[a-fA-F0-9]{6}$'); //Short Web 6-digit HEX

//We can use these functions to do different types of conversions that we normally wouldn't be able to do

String colorToString(Color color) {
  return ("0x${(color.toHexString()).toLowerCase()}");
}

String locationToString(LatLng latLng) {
  String latLngBuffer = latLng.toString();
  latLngBuffer = latLngBuffer.replaceAll("LatLng(", "");
  latLngBuffer = latLngBuffer.replaceAll(")", "");

  return latLngBuffer;
}

LatLng stringToLocation(String string) {
  //You must have LatLng() in the string otherwise you have to use locationToString first
  string = string.replaceAll(RegExp(r'\(|\)'), '');
  string = string.replaceAll(' ', '');
  if (RegExp(
          r'([+-]?(?=\.\d|\d)(?:\d+)?(?:\.?\d*))(?:[Ee]([+-]?\d+))?,([+-]?(?=\.\d|\d)(?:\d+)?(?:\.?\d*))(?:[Ee]([+-]?\d+))?')
      .hasMatch(string)) {
    List<String> latLngBuffer = string.split(",");
    return LatLng(double.parse(latLngBuffer[0].trim()),
        double.parse(latLngBuffer[1].trim()));
  } else {
    //If something isn't working, let's just return a generic LatLng()
    return const LatLng(640, 640);
  }
}

MapType stringToMapType(String maptype) {
//We're going to use this function to "do a String conversion to MapType"
  switch (maptype) {
    case ("MapType.normal"):
      return MapType.normal;
    case ("MapType.hybrid"):
      return MapType.hybrid;
    case ("MapType.terrain"):
      return MapType.terrain;
    case ("MapType.satellite"):
      return MapType.satellite;
    default:
      return MapType.normal;
  }
}

String mapTypeToString(MapType maptype) {
  switch (maptype) {
    case MapType.normal:
      return "Standard";
    case MapType.hybrid:
      return "Hybrid";
    case MapType.terrain:
      return "Terrain";
    case MapType.satellite:
      return "Satellite";
    default:
      return "N/A";
  }
}

class OdysseyDatabase {
  static final OdysseyDatabase instance = OdysseyDatabase._init();
  static Database? _database;
  OdysseyDatabase._init();

  Future<Database> _initDB(String fpath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fpath);
    print(path);
    pathBuffer =
        path; //We wanna use this variable in the initState so that we don't read a dead DB

    return await openDatabase(path,
        version: 2, onCreate: createDB, onUpgrade: upgradeDB);
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('OdysseyDB.db');
    return _database!;
  }

  Future<void> createDB(Database db, int version) async {
    await db.execute(
        'CREATE TABLE Pins (id INTEGER, caption TEXT, color TEXT, lat FLOAT, lng FLOAT, date TEXT, location TEXT, shape TEXT, note MEDIUMTEXT, photo LONGBLOB, waypoint INTEGER)');
    await db.execute(
        'CREATE TABLE Prefs (mapcenterlat FLOAT, mapcenterlng FLOAT, maplayer TEXT, bearing INT(255), pincolor TEXT, mapzoom INT(255), onboarding TINYINT)');
    await db.rawInsert(
        'INSERT INTO Prefs (mapcenterlat, mapcenterlng, maplayer, bearing, pincolor, mapzoom, onboarding) VALUES(?, ?, ?, ?, ?, ?, ?)',
        [
          defaultCenterLat,
          defaultCenterLng,
          defaultMapType.toString(),
          '$defaultBearing',
          defaultPinColor,
          '$defaultMapZoom',
          '1'
        ]);

    print("DB Made!");
    onboarding = 1;
  }

  Future<void> addPinDB(
      int id,
      String caption,
      String date,
      Color color,
      String shape,
      LatLng latLng,
      String location,
      String note,
      Uint8List? photo,
      int? waypoint) async {
    final db = await instance.database;

    double lat = latLng.latitude;
    double lng = latLng.longitude;

    await db.rawInsert(
        'INSERT INTO Pins (id, caption, color, lat, lng, date, location, shape, note, photo, waypoint) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          '$id',
          caption,
          colorToString(color),
          '$lat',
          '$lng',
          date,
          location,
          shape,
          note,
          photo,
          waypoint
        ]);
  }

  Future<void> closeDB() async {
    final db = await instance.database;
    await db.close();
    _database = null;
  }

  Future<void> updatePrefsDB(double mapZoom, double bearing, MapType mt) async {
    final db = await instance.database;
    print(
        "Updating values (Zoom, Bearing, Map Details): $mapZoom, $bearing, $mt");
    /*    We're going to use this function to update all of the rows in Prefs
    Depreciating Center latLng here because we're not using it...
 
    Hijacking the pincolors pref because it's redundant when populateMapfromState assigns the last pin's color as current color
        Since I never thought to assign an ID to prefs because I didn't orgininally think that I needed it, will use the now redundant variable as a mock ID
 */
    await db.rawUpdate(
        '''UPDATE Prefs SET mapzoom = ?, bearing = ?, maplayer = ? WHERE pincolor = ?''',
        [mapZoom, bearing, mt.toString(), '0xffff0000']);
  }

  Future<void> updatePinsDB(int id, content, String type) async {
    //What are we updating, it's new contents and what kind it is
    final db = await instance.database;

    switch (type) {
      case "latlng":
        double lat = content.latitude;
        double lng = content.longitude;
        await db.rawUpdate('''UPDATE Pins SET lat = ?, lng = ? WHERE id = ?''',
            [lat, lng, id]);
        break;

      case "location":
        await db.rawUpdate(
            '''UPDATE Pins SET location = ? WHERE id = ?''', [content, id]);
        break;

      case "caption":
        await db.rawUpdate(
            '''UPDATE Pins SET caption = ? WHERE id = ?''', [content, id]);
        break;

      case "note":
        await db.rawUpdate(
            '''UPDATE Pins SET note = ? WHERE id = ?''', [content, id]);
        break;

      case "color":
        await db.rawUpdate('''UPDATE Pins SET color = ? WHERE id = ?''',
            [colorToString(content), id]);
        break;

      case "shape":
        await db.rawUpdate(
            '''UPDATE Pins SET shape = ? WHERE id = ?''', [content, id]);
        break;

      case "photo":
        await db.rawUpdate(
            '''UPDATE Pins SET photo = ? WHERE id = ?''', [content, id]);
        break;

      case "waypoint":
        //We Need To Rebalance The Test Of The Waypoint IDs
        await db.rawUpdate(
            '''UPDATE Pins SET waypoint = ? WHERE id = ?''', [content, id]);
        break;
      case "id":
        //We Need To Rebalance The Test Of The Waypoint IDs
        await db.rawUpdate(
            '''UPDATE Pins SET id = ? WHERE id = ?''', [content, id]);
        break;
    }
  }

  Future<void> initStatefromDB() async {
    /* Let's using this function to fill up the map and Journal when booting the app
    Is using all these variables the way that I am the smartest way to do it?
    Probably not but I'll figure something out later maybe type type-casting is the right way to go */
    final db = await instance.database;

    if (pathBuffer != "") {
      //Load Prefs Data
      List<Map<String, dynamic>> prefsdbResults = await db.query("Prefs");
      if (prefsdbResults.isNotEmpty) {
        mapZoom =
            double.tryParse(prefsdbResults[0]['mapzoom']?.toString() ?? '') ??
                defaultMapZoom;
        mapType = stringToMapType(prefsdbResults[0]['maplayer']?.toString() ??
            defaultMapType.toString());
        bearing =
            double.tryParse(prefsdbResults[0]['bearing']?.toString() ?? '') ??
                defaultBearing;
      }

      //Load User Data
      List<Map<String, dynamic>> pinsdbResults =
          await db.query("Pins", orderBy: "id ASC");
      if (pinsdbResults.isEmpty) return;

      List<Map<String, dynamic>> waypointCounterBuffer =
          await db.query("Pins", columns: ["MAX(waypoint)"]);
      if (waypointCounterBuffer.isNotEmpty) {
        waypointCounter = int.tryParse(
                waypointCounterBuffer[0]['MAX(waypoint)']?.toString() ?? '0') ??
            0;
      }

      pinCounter = pinsdbResults.length;

      /* This part is the star of the show, we are parsing everything from the Pins DB
      Then by counter  we are attempting, one by one to place everything on the map */
      for (int i = 0; i <= pinCounter - 1; i++) {
        final int rowId =
            int.tryParse(pinsdbResults[i]["id"].toString()) ?? (i + 1);

        //Parse the Pin's Color
        //If for whatever reason there is an issue parsing the color HEX...

        if ((!hexColorRegexFull
            .hasMatch(pinsdbResults[i]["color"].toString()))) {
          print("Error With Pin: $rowId");
          print(
              "We're going to need to fix it otherwise we will run into issues...");
          await db.rawUpdate('''UPDATE Pins SET color = ? WHERE id = ?''',
              [defaultPinColor, rowId]);
        }

        pincolor = Color(int.tryParse(pinsdbResults[i]["color"].toString()) ??
            int.parse(defaultPinColor));

        //Parse the Pin's Lat and Lng
        LatLng latLng = const LatLng(0, 0);
        if (double.tryParse(pinsdbResults[i]["lat"].toString()) == null ||
            double.tryParse(pinsdbResults[i]["lng"].toString()) == null) {
          //If we run into an issue or something else, let's just not display the pin...

          print("Error With Pin: $rowId");
          print(
              "We're going to need to fix it otherwise we will run into issues...");

          await db.rawUpdate(
              '''UPDATE Pins SET lat = ?, lng = ? WHERE id = ?''',
              [0.0, 0.0, rowId]);
        } else {
          latLng = LatLng(
              double.tryParse(pinsdbResults[i]["lat"].toString()) ?? 0.0,
              double.tryParse(pinsdbResults[i]["lng"].toString()) ?? 0.0);
        }

        pins.add(PinData(
            pinid: i,
            pincolor: pincolor,
            pincoor: latLng,
            pindate: pinsdbResults[i]["date"].toString(),
            pinnote: pinsdbResults[i]["note"].toString(),
            pincaption: pinsdbResults[i]["caption"].toString(),
            pinshape: pinsdbResults[i]["shape"].toString(),
            pinlocation: pinsdbResults[i]["location"].toString(),
            pinphoto: pinsdbResults[i]["photo"],
            pinwaypoint: pinsdbResults[i]["waypoint"]));
      }
    } else {
      print("Empty/No DB, Skipping...");
    }
  }

  Future<void> initDBfromState() async {
    await clearPinsDB(); //We need to clean out the existing DB and reappend it
    for (int i = 0; i < pins.length; i++) {
      await addPinDB(
          i + 1,
          pins[i].pincaption ?? "",
          pins[i].pindate ?? "",
          pins[i].pincolor,
          pins[i].pinshape,
          pins[i].pincoor,
          pins[i].pinlocation,
          pins[i].pinnote ?? "",
          pins[i].pinphoto,
          pins[i].pinwaypoint);
    }
  }

  Future<void> resetDB() async {
    final db = await instance.database;
    await db.delete("Pins");
    await db.delete("Prefs");
    await db.rawInsert(
        'INSERT INTO Prefs (mapcenterlat, mapcenterlng, maplayer, bearing, pincolor, mapzoom, onboarding) VALUES(?, ?, ?, ?, ?, ?, ?)',
        [
          defaultCenterLat,
          defaultCenterLng,
          defaultMapType.toString(),
          '$defaultBearing',
          defaultPinColor,
          '$defaultMapZoom',
          0
        ]);
  }

  Future<void> upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < newVersion) {
      switch (oldVersion) {
        //If DB version is version 1, it needs to pick up ALL the newer changes, not just the latest ones
        case 1:
          print("Updating DB to Version 2...");
          //Version 2 Changes
          await db.execute(
              "ALTER TABLE Pins ADD COLUMN shape TEXT DEFAULT '$defaultPinShape' NOT NULL;");
          await db.execute(
              "ALTER TABLE Pins ADD COLUMN note MEDIUMTEXT DEFAULT '' NOT NULL;");
          await db.execute("ALTER TABLE Pins ADD COLUMN photo LONGBLOB;");
          await db.execute("ALTER TABLE Pins ADD COLUMN waypoint INTEGER;");
          await db.execute(
              "ALTER TABLE Prefs ADD COLUMN onboarding TINYINT DEFAULT '1' NOT NULL;");
          print("Update Complete.");
          break;
        default:
          print("No changes made to DB...");
          break;
      }
    }
  }

  Future<void> deletePinDB(int id) async {
    final db = await instance.database;
    await db.rawDelete('DELETE FROM Pins WHERE id = ?', [id]);
    await db.rawUpdate('UPDATE Pins SET id = id - 1 WHERE id > ?', [id]);
    await db.rawUpdate(
        'UPDATE Pins SET waypoint = waypoint - 1 WHERE id >= ? AND waypoint IS NOT NULL',
        [id]);
  }

  Future<int?> getPinByLatLngDB(LatLng latLng) async {
    //Why does this function exist? Well if we have a filter turned on, the Pins List can't be trusted, so we have have to dig into the DB to find the index
    final db = await instance.database;

    final rows = await db.query(
      'Pins',
      columns: ['id'],
      where: 'lat = ? AND lng = ?',
      whereArgs: [latLng.latitude, latLng.longitude],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['id'] as int;
  }

  Future<LatLng?> getLatLngByPin(int id) async {
    final db = await instance.database;
    List<Map<String, dynamic>> pinsdbResults = await db
        .query("Pins", orderBy: "id ASC", where: 'id = ?', whereArgs: [id]);
    if (pinsdbResults.isEmpty) return null;
    if (double.tryParse(pinsdbResults.first["lat"].toString()) == null ||
        double.tryParse(pinsdbResults.first["lng"].toString()) == null) {
      return null;
    } else {
      return LatLng(
          double.tryParse(pinsdbResults.first["lat"].toString()) ?? 0.0,
          double.tryParse(pinsdbResults.first["lng"].toString()) ?? 0.0);
    }
  }

  Future<void> deletePinbyLatLngDB(LatLng latLng) async {
    int? id = await getPinByLatLngDB(latLng);
    if (id != null) {
      await deletePinDB(id);
    }
  }

  Future<void> deleteWaypointDB(int id) async {
    final db = await instance.database;
    await db.rawUpdate('UPDATE Pins Set waypoint = NULL WHERE id = ?', [id]);
    await db.rawUpdate(
        'UPDATE Pins SET waypoint = waypoint - 1 WHERE id > ? AND waypoint IS NOT NULL',
        [id]);
  }

  Future<void> clearPinsDB() async {
    final db = await instance.database;
    await db.delete("Pins");
  }

  Future<void> clearWaypointsDB() async {
    final db = await instance.database;
    await db.rawUpdate('UPDATE Pins Set waypoint = NULL');
  }

  Future<void> clearPhotosDB() async {
    final db = await instance.database;
    await db.rawUpdate('UPDATE Pins Set photo = NULL');
  }
}

//This code will be reserved for a future version of Odyssey for the Web
class OdysseyDatabaseWeb {
  static final OdysseyDatabaseWeb instance = OdysseyDatabaseWeb._init();
  OdysseyDatabaseWeb._init();

  Future<void> initStatefromDB() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    mapZoom = prefs.getDouble("mapZoom") ?? defaultMapZoom;
    mapType = stringToMapType(
        prefs.getString("mapType") ?? defaultMapType.toString());
    bearing = prefs.getDouble("bearing") ?? defaultBearing;

    pinCounter = prefs.getInt("counter") ?? pinCounter;

    for (int i = 0; i <= pinCounter - 1; i++) {
      final List<String>? pinData = prefs.getStringList("pin_$i");
      if (pinData == null || pinData.length < 10) continue;

      pincolor = Color(int.tryParse(pinData[2]) ?? int.parse(defaultPinColor));

      LatLng latLng = LatLng(double.tryParse(pinData[3]) ?? 0.0,
          double.tryParse(pinData[4]) ?? 0.0);

      pins.add(PinData(
          pinid: i,
          pincolor: pincolor,
          pincoor: latLng,
          pincaption: pinData[0],
          pindate: pinData[1],
          pinshape: pinData[5].isNotEmpty ? pinData[5] : defaultPinShape,
          pinlocation: pinData[6].isNotEmpty ? pinData[6] : "Location N/A",
          pinnote: pinData[7],
          //pinphoto: Uint8List(int.tryParse(pinData[8])),
          pinwaypoint: int.tryParse(pinData[9])));
    }
  }

  Future<void> updatePrefsDB(double mapZoom, double bearing, MapType mt) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble("mapZoom", mapZoom);
    await prefs.setDouble("bearing", bearing);
    await prefs.setString("mapType", mt.toString());
  }

  Future<void> addPinDB(
      int id,
      String caption,
      String date,
      Color color,
      String shape,
      LatLng latLng,
      String location,
      String note,
      Uint8List? photo,
      int? waypoint) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    double lat = latLng.latitude;
    double lng = latLng.longitude;

    await prefs.setStringList('pin_$id', [
      caption,
      date,
      colorToString(color),
      '$lat',
      '$lng',
      shape,
      location,
      note,
      photo.toString(),
      waypoint.toString()
    ]);
  }

  Future<void> deletePinDB(int id) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('pin_$id');
  }

  Future<void> clearPinsDB() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
