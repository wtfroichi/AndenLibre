import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/adif_stations.dart';
import '../core/constants/app_strings.dart';
import '../core/theme/operator_themes.dart';
import '../models/ticket_model.dart';

class LiveActivityException implements Exception {
  final String message;

  const LiveActivityException(this.message);
}

class LiveActivityService {
  static final LiveActivityService instance = LiveActivityService._();
  LiveActivityService._();

  static bool get supportsLiveActivities =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static const MethodChannel _androidChannel =
      MethodChannel('com.rprieto.andenlibre/live_activity');
  static const MethodChannel _iosNativeChannel =
      MethodChannel('com.rprieto.andenlibre/live_activity');
  static const int _androidNotificationId = 4201;
  static const String _storedActivityIdKey = 'live_activity_id';
  static const String _storedTicketIdKey = 'live_activity_ticket_id';
  static const String _autoSuppressedTicketIdKey =
      'live_activity_auto_suppressed_ticket_id';
  bool _isInitialized = false;
  Future<void>? _initialization;
  String? _activeActivityId;
  String? _activeTicketId;

  String? get activeActivityId => _activeActivityId;
  bool get hasActiveActivity => _activeActivityId != null;
  String? get activeTicketId => _activeTicketId;

  String _nativeErrorDetail(Object error) {
    if (error is PlatformException) {
      final details = error.details == null ? '' : ' · ${error.details}';
      return '${error.code}: ${error.message ?? error.toString()}$details';
    }
    return error.toString();
  }

  String _stationCodeForActivity(String code) {
    final trimmed = code.trim();
    final station = RegExp(r'^\d+$').hasMatch(trimmed)
        ? AdifStations.resolveName(trimmed)
        : trimmed;
    return _nonEmpty(station);
  }

  String _nonEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? AppStrings.liveActivityUnavailableValue : trimmed;
  }

  String _cleanIdentifier(String value) {
    final identifier = value.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    return identifier.isEmpty
        ? AppStrings.liveActivityUnavailableValue
        : identifier;
  }

  String _colorToken(Color color) =>
      color.toARGB32().toRadixString(16).padLeft(8, '0');

  String _normalizeActivityId(String value) {
    final hex = value.replaceAll(RegExp(r'[^A-Fa-f0-9]'), '').toLowerCase();
    if (hex.length != 32) {
      throw const FormatException('Live Activity identifier is not a UUID.');
    }
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  Future<void> init() async {
    if (_isInitialized) return;
    final pendingInitialization = _initialization;
    if (pendingInitialization != null) {
      await pendingInitialization;
      return;
    }

    final initialization = _initialize();
    _initialization = initialization;
    try {
      await initialization;
    } finally {
      _initialization = null;
    }
  }

  Future<void> _initialize() async {
    if (!supportsLiveActivities) {
      _isInitialized = true;
      return;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _isInitialized = true;
    } else {
      // Use the app's native channel so the app and widget extension share the
      // exact ActivityAttributes type and App Group payload contract.
      _isInitialized = true;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedId = prefs.getString(_storedActivityIdKey);
      final ticketId = prefs.getString(_storedTicketIdKey);
      if (storedId == null || ticketId == null) return;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        _activeActivityId = storedId;
        _activeTicketId = ticketId;
      } else {
        _activeActivityId = _normalizeActivityId(storedId);
        _activeTicketId = ticketId;
      }
    } catch (_) {}
  }

  Future<String?> startOrUpdateActivity(TicketModel ticket) async {
    await init();
    if (!supportsLiveActivities) return null;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final enabled = await _androidChannel
                .invokeMethod<bool>('areNotificationsEnabled') ??
            false;
        if (!enabled) {
          await _androidChannel
              .invokeMethod<bool>('requestNotificationPermission');
        }

        final departure = ticket.departureTime;
        final arrival = ticket.arrivalTime;
        final style =
            OperatorThemes.forTrain(ticket.operator, ticket.trainType);
        final result =
            await _androidChannel.invokeMethod<int>('startOrUpdate', {
          'notificationId': _androidNotificationId,
          'ticketId': ticket.id,
          'origin': _stationCodeForActivity(ticket.originCode),
          'destination': _stationCodeForActivity(ticket.destinationCode),
          'departureTime':
              '${departure.hour.toString().padLeft(2, '0')}:${departure.minute.toString().padLeft(2, '0')}',
          'arrivalTime':
              '${arrival.hour.toString().padLeft(2, '0')}:${arrival.minute.toString().padLeft(2, '0')}',
          'platform': _nonEmpty(ticket.platform ?? ''),
          'coach': _nonEmpty(ticket.coach),
          'seat': _nonEmpty(ticket.seat),
          'operatorName': _nonEmpty(style.name),
          'operatorPrimary': style.primary.toARGB32(),
          'trainNumber': _cleanIdentifier(ticket.trainNumber),
          'progress': (_tripProgress(ticket) * 100).round(),
        });
        final id = result?.toString() ?? _androidNotificationId.toString();
        await _rememberActivity(id, ticket.id);
        return id;
      } on PlatformException catch (error) {
        throw LiveActivityException(
          '${AppStrings.liveActivitySetupError} (${_nativeErrorDetail(error)})',
        );
      }
    }

    final departure = ticket.departureTime;
    final arrival = ticket.arrivalTime;
    final style = OperatorThemes.forTrain(
      ticket.operator,
      ticket.trainType,
      isDark: true,
    );
    final activityData = <String, dynamic>{
      'ticketId': ticket.id,
      'trainNumber': _cleanIdentifier(ticket.trainNumber),
      'operatorName': _nonEmpty(
        style.name,
      ),
      'operatorPrimary': _colorToken(style.primary),
      'operatorAccent': _colorToken(style.accent),
      'originCode': _stationCodeForActivity(ticket.originCode),
      'destinationCode': _stationCodeForActivity(ticket.destinationCode),
      'departureTime':
          '${departure.hour.toString().padLeft(2, '0')}:${departure.minute.toString().padLeft(2, '0')}',
      'arrivalTime':
          '${arrival.hour.toString().padLeft(2, '0')}:${arrival.minute.toString().padLeft(2, '0')}',
      'platform': _nonEmpty(ticket.platform ?? ''),
      'coach': _nonEmpty(ticket.coach),
      'seat': _nonEmpty(ticket.seat),
      'progress': _tripProgress(ticket),
      'departureEpochMs': ticket.departureTime.millisecondsSinceEpoch,
      'arrivalEpochMs': ticket.arrivalTime.millisecondsSinceEpoch,
      'intermediateStopsJson': jsonEncode(<Map<String, dynamic>>[]),
      'statusText': _nonEmpty(AppStrings.stationStatusOnTime),
    };

    return _startOrUpdateNativeActivity(activityData);
  }

  Future<void> endActivity([String? activityId]) async {
    if (!supportsLiveActivities) return;
    final id = activityId ?? _activeActivityId;
    if (id == null) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _androidChannel.invokeMethod<void>(
          'end',
          int.tryParse(id) ?? _androidNotificationId,
        );
        await _forgetActivity();
      } on PlatformException catch (error) {
        throw LiveActivityException(
          '${AppStrings.liveActivityEndError} (${_nativeErrorDetail(error)})',
        );
      }
      return;
    }
    try {
      final normalizedId = _normalizeActivityId(id);
      await _iosNativeChannel.invokeMethod<void>('end', normalizedId);
      if (_activeActivityId == normalizedId) await _forgetActivity();
    } catch (error) {
      throw LiveActivityException(
        '${AppStrings.liveActivityEndError} (${_nativeErrorDetail(error)})',
      );
    }
  }

  Future<String> _startNativeActivity(Map<String, dynamic> activityData) async {
    try {
      final id = await _iosNativeChannel.invokeMethod<String>(
        'start',
        activityData,
      );
      if (id == null) {
        throw const LiveActivityException(AppStrings.liveActivitySetupError);
      }
      final normalizedId = _normalizeActivityId(id);
      _activeActivityId = normalizedId;
      final ticketId = activityData['ticketId']?.toString();
      if (ticketId != null) await _rememberActivity(normalizedId, ticketId);
      return normalizedId;
    } catch (error) {
      throw LiveActivityException(
        '${AppStrings.liveActivitySetupError} (${_nativeErrorDetail(error)})',
      );
    }
  }

  Future<String> _startOrUpdateNativeActivity(
    Map<String, dynamic> activityData,
  ) async {
    try {
      final id = _activeActivityId;
      if (id != null) {
        final newId = await _iosNativeChannel.invokeMethod<String>('update', {
          'activityId': id,
          'data': activityData,
        });
        final ticketId = activityData['ticketId']?.toString();
        final effectiveId = newId ?? id;
        if (ticketId != null) await _rememberActivity(effectiveId, ticketId);
        return effectiveId;
      }
      return await _startNativeActivity(activityData);
    } catch (error) {
      throw LiveActivityException(
        '${AppStrings.liveActivitySetupError} (${_nativeErrorDetail(error)})',
      );
    }
  }

  double _tripProgress(TicketModel ticket) {
    final total = ticket.arrivalTime.difference(ticket.departureTime);
    if (total.inSeconds <= 0) return 0;
    return DateTime.now()
            .difference(ticket.departureTime)
            .inSeconds
            .toDouble()
            .clamp(0, total.inSeconds)
            .toDouble() /
        total.inSeconds;
  }

  Future<void> _rememberActivity(String activityId, String ticketId) async {
    _activeActivityId = activityId;
    _activeTicketId = ticketId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storedActivityIdKey, activityId);
    await prefs.setString(_storedTicketIdKey, ticketId);
  }

  Future<void> _forgetActivity() async {
    _activeActivityId = null;
    _activeTicketId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storedActivityIdKey);
    await prefs.remove(_storedTicketIdKey);
  }

  Future<bool> isAutomaticActivitySuppressed(String ticketId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_autoSuppressedTicketIdKey) == ticketId;
  }

  Future<void> suppressAutomaticActivity(String ticketId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_autoSuppressedTicketIdKey, ticketId);
  }

  Future<void> allowAutomaticActivity(String ticketId) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_autoSuppressedTicketIdKey) == ticketId) {
      await prefs.remove(_autoSuppressedTicketIdKey);
    }
  }
}
