import 'package:flutter/foundation.dart';
import 'dart:ui' show Locale;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/adif_stations.dart';
import '../core/theme/app_theme.dart';
import 'station_widget_cache.dart';

class SettingsService extends ChangeNotifier {
  static const String _keyDefaultStation = 'settings_default_station';
  static const String _keyNearestStation = 'settings_nearest_station';
  static const String _keyLiveActivities = 'settings_live_activities_enabled';
  static const String _keyAppTheme = 'settings_app_theme';
  static const String _keyTicketReminders = 'settings_ticket_reminders';
  static const String _keyPreferredLanguage = 'settings_preferred_language';
  static const String _keyWidgetStationMode = 'settings_widget_station_mode';
  static const String _keyWidgetCustomStation =
      'settings_widget_custom_station';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://tzfmyfyecfzanjokeugy.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_inw5P8_x_530ztDwY7xnGg_gqlDCjrU',
  );

  String _defaultStationCode = '22100';
  bool _useNearestStation = false;
  bool _liveActivitiesEnabled = true;
  bool _ticketRemindersEnabled = false;
  String _preferredLanguage = 'system';
  String _appThemeId = AppTheme.defaultPaletteId;
  String _widgetStationMode = 'nearest';
  String _widgetCustomStationCode = '22100';

  String get defaultStationCode => _defaultStationCode;
  bool get useNearestStation => _useNearestStation;
  bool get liveActivitiesEnabled => _liveActivitiesEnabled;
  bool get ticketRemindersEnabled => _ticketRemindersEnabled;
  String get appThemeId => _appThemeId;
  String get preferredLanguage => _preferredLanguage;
  String get widgetStationMode => _widgetStationMode;
  String get widgetCustomStationCode => _widgetCustomStationCode;
  Locale? get locale =>
      _preferredLanguage == 'system' ? null : Locale(_preferredLanguage);
  bool get useLiveSupabase => true;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await StationWidgetCache.configureBackend(supabaseUrl, supabaseAnonKey);
      final savedStation = prefs.getString(_keyDefaultStation) ?? '22100';
      _defaultStationCode =
          AdifStations.byCode(savedStation)?.adifCode ?? '22100';
      _widgetStationMode = prefs.getString(_keyWidgetStationMode) ?? 'nearest';
      if (!{'nearest', 'default', 'custom'}.contains(_widgetStationMode)) {
        _widgetStationMode = 'nearest';
      }
      _widgetCustomStationCode = AdifStations.byCode(
            prefs.getString(_keyWidgetCustomStation) ?? '22100',
          )?.adifCode ??
          '22100';
      _useNearestStation = prefs.getBool(_keyNearestStation) ?? false;
      _liveActivitiesEnabled = prefs.getBool(_keyLiveActivities) ?? true;
      _ticketRemindersEnabled = prefs.getBool(_keyTicketReminders) ?? false;
      _preferredLanguage = prefs.getString(_keyPreferredLanguage) ?? 'system';
      if (!{'system', 'gl', 'es', 'ca', 'eu', 'pt'}
          .contains(_preferredLanguage)) {
        _preferredLanguage = 'system';
      }
      final savedTheme = prefs.getString(_keyAppTheme);
      if (savedTheme != null &&
          AppTheme.palettes.any((palette) => palette.id == savedTheme)) {
        _appThemeId = savedTheme;
      }
      final station = AdifStations.byCode(_defaultStationCode);
      if (station != null) {
        await StationWidgetCache.updateDefaultStation(station);
      }
      final customStation = AdifStations.byCode(_widgetCustomStationCode);
      await StationWidgetCache.updateStationMode(
        mode: _widgetStationMode,
        stationCode: customStation?.adifCode,
        stationName: customStation?.name,
      );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> updateSettings({
    String? defaultStationCode,
    bool? useNearestStation,
    bool? liveActivitiesEnabled,
    bool? ticketRemindersEnabled,
    String? appThemeId,
    String? preferredLanguage,
    String? widgetStationMode,
    String? widgetCustomStationCode,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    if (defaultStationCode != null) {
      _defaultStationCode = defaultStationCode;
      await prefs.setString(_keyDefaultStation, _defaultStationCode);
      final station = AdifStations.byCode(_defaultStationCode);
      if (station != null) {
        await StationWidgetCache.updateDefaultStation(station);
      }
    }
    if (useNearestStation != null) {
      _useNearestStation = useNearestStation;
      await prefs.setBool(_keyNearestStation, _useNearestStation);
    }
    if (liveActivitiesEnabled != null) {
      _liveActivitiesEnabled = liveActivitiesEnabled;
      await prefs.setBool(_keyLiveActivities, _liveActivitiesEnabled);
    }
    if (ticketRemindersEnabled != null) {
      _ticketRemindersEnabled = ticketRemindersEnabled;
      await prefs.setBool(_keyTicketReminders, _ticketRemindersEnabled);
    }
    if (appThemeId != null &&
        AppTheme.palettes.any((palette) => palette.id == appThemeId)) {
      _appThemeId = appThemeId;
      await prefs.setString(_keyAppTheme, _appThemeId);
    }
    if (preferredLanguage != null &&
        {'system', 'gl', 'es', 'ca', 'eu', 'pt'}.contains(preferredLanguage)) {
      _preferredLanguage = preferredLanguage;
      await prefs.setString(_keyPreferredLanguage, preferredLanguage);
    }
    if (widgetStationMode != null &&
        {'nearest', 'default', 'custom'}.contains(widgetStationMode)) {
      _widgetStationMode = widgetStationMode;
      await prefs.setString(_keyWidgetStationMode, _widgetStationMode);
    }
    if (widgetCustomStationCode != null) {
      final station = AdifStations.byCode(widgetCustomStationCode);
      if (station != null) {
        _widgetCustomStationCode = station.adifCode;
        await prefs.setString(
            _keyWidgetCustomStation, _widgetCustomStationCode);
      }
    }
    if (widgetStationMode != null || widgetCustomStationCode != null) {
      final station = AdifStations.byCode(_widgetCustomStationCode);
      await StationWidgetCache.updateStationMode(
        mode: _widgetStationMode,
        stationCode: station?.adifCode,
        stationName: station?.name,
      );
    }

    notifyListeners();
  }
}
