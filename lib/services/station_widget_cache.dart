import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../core/constants/adif_stations.dart';
import '../models/station_board_model.dart';

abstract final class StationWidgetCache {
  static const MethodChannel _channel =
      MethodChannel('com.rprieto.andenlibre/widget-cache');

  static Future<void> configureBackend(String url, String anonKey) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('configureBackend', {
        'url': url,
        'anonKey': anonKey,
      });
    } on MissingPluginException {
      debugPrint('O widget de estación non está dispoñible nesta aplicación.');
    } on PlatformException catch (error) {
      debugPrint('Non se puido configurar o widget: ${error.message}');
    }
  }

  static Future<void> updateDefaultStation(StationInfo station) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('updateDefaultStation', {
        'stationCode': station.adifCode,
        'stationName': station.name,
      });
    } on MissingPluginException {
      debugPrint('O widget de estación non está dispoñible nesta aplicación.');
    } on PlatformException catch (error) {
      debugPrint(
          'Non se puido actualizar a estación do widget: ${error.message}');
    }
  }

  static Future<void> cacheDepartures(
    StationInfo station,
    List<StationBoardItem> items,
  ) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('cacheDepartures', {
        'stationCode': station.adifCode,
        'stationName': station.name,
        'departuresJson': jsonEncode(items.map((item) {
          return {
            ...item.toJson(),
            'destination': AdifStations.resolveName(item.destination),
          };
        }).toList()),
      });
    } on MissingPluginException {
      debugPrint('O widget de estación non está dispoñible nesta aplicación.');
    } on PlatformException catch (error) {
      debugPrint(
          'Non se puideron gardar as saídas para o widget: ${error.message}');
    }
  }

  static Future<void> updateStationMode({
    required String mode,
    String? stationCode,
    String? stationName,
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('updateWidgetStationMode', {
        'mode': mode,
        if (stationCode != null) 'stationCode': stationCode,
        if (stationName != null) 'stationName': stationName,
      });
    } on MissingPluginException {
      debugPrint('O widget de estación non está dispoñible nesta aplicación.');
    } on PlatformException catch (error) {
      debugPrint(
          'Non se puido actualizar a estación do widget: ${error.message}');
    }
  }

  static Future<void> updateLastLocation({
    required double latitude,
    required double longitude,
    required StationInfo station,
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('updateLastLocation', {
        'latitude': latitude,
        'longitude': longitude,
        'stationCode': station.adifCode,
        'stationName': station.name,
      });
    } on MissingPluginException {
      debugPrint('O widget de estación non está dispoñible nesta aplicación.');
    } on PlatformException catch (error) {
      debugPrint(
          'Non se puido actualizar a localización do widget: ${error.message}');
    }
  }
}
