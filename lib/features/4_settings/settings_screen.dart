import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';

import '../../core/constants/adif_stations.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/station_picker_field.dart';
import '../../services/auth_sync_service.dart';
import '../../services/adif_live_repository.dart';
import '../../services/settings_service.dart';
import '../../services/ticket_reminder_service.dart';
import '../../services/station_location_service.dart';
import 'account_auth_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final SettingsService settingsService;
  final AdifLiveRepository adifRepository;
  final AuthSyncService authSyncService;
  final TicketReminderService ticketReminderService;

  const SettingsScreen({
    super.key,
    required this.settingsService,
    required this.adifRepository,
    required this.authSyncService,
    required this.ticketReminderService,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _liveActivities;
  late bool _ticketReminders;
  late bool _useNearestStation;
  late String _defaultStation;
  late String _preferredLanguage;
  late String _widgetStationMode;
  late String _widgetCustomStation;
  bool _isLocatingNearest = false;

  @override
  void initState() {
    super.initState();
    final s = widget.settingsService;
    _liveActivities = s.liveActivitiesEnabled;
    _ticketReminders = s.ticketRemindersEnabled;
    _useNearestStation = s.useNearestStation;
    _defaultStation = s.defaultStationCode;
    _preferredLanguage = s.preferredLanguage;
    _widgetStationMode = s.widgetStationMode;
    _widgetCustomStation = s.widgetCustomStationCode;
    s.addListener(_syncSettingsFromService);
  }

  @override
  void dispose() {
    widget.settingsService.removeListener(_syncSettingsFromService);
    super.dispose();
  }

  void _syncSettingsFromService() {
    if (!mounted) return;
    final service = widget.settingsService;
    setState(() {
      _liveActivities = service.liveActivitiesEnabled;
      _ticketReminders = service.ticketRemindersEnabled;
      _useNearestStation = service.useNearestStation;
      _defaultStation = service.defaultStationCode;
      _preferredLanguage = service.preferredLanguage;
      _widgetStationMode = service.widgetStationMode;
      _widgetCustomStation = service.widgetCustomStationCode;
    });
  }

  Future<void> _setTicketReminders(bool enabled) async {
    if (enabled) {
      final granted = await widget.ticketReminderService.setEnabled(true);
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(AppStrings.settingsTicketRemindersPermissionDenied),
            ),
          );
        }
        return;
      }
    } else {
      await widget.ticketReminderService.setEnabled(false);
    }
    await widget.settingsService
        .updateSettings(ticketRemindersEnabled: enabled);
    if (mounted) setState(() => _ticketReminders = enabled);
  }

  Future<void> _saveSettings() async {
    await widget.settingsService.updateSettings(
      liveActivitiesEnabled: _liveActivities,
      defaultStationCode: _defaultStation,
      useNearestStation: _useNearestStation,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.settingsSavedSuccess),
          backgroundColor: AppTheme.adifTeal,
        ),
      );
    }
  }

  Future<void> _setPreferredLanguage(String? language) async {
    if (language == null || language == _preferredLanguage) return;
    setState(() => _preferredLanguage = language);
    await widget.settingsService.updateSettings(preferredLanguage: language);
    await widget.authSyncService.syncPreferredLanguage(language);
  }

  Future<void> _setWidgetStationMode(String mode) async {
    setState(() => _widgetStationMode = mode);
    if (mode == 'nearest') await _selectNearestStation();
    await widget.settingsService.updateSettings(widgetStationMode: mode);
  }

  Future<void> _setWidgetCustomStation(StationInfo station) async {
    setState(() => _widgetCustomStation = station.adifCode);
    await widget.settingsService.updateSettings(
      widgetStationMode: 'custom',
      widgetCustomStationCode: station.adifCode,
    );
  }

  Future<void> _selectNearestStation() async {
    if (_isLocatingNearest) return;
    setState(() => _isLocatingNearest = true);
    try {
      final station = await StationLocationService().findNearestStation();
      await widget.settingsService.updateSettings(
        defaultStationCode: station.adifCode,
        useNearestStation: true,
      );
      if (!mounted) return;
      setState(() {
        _defaultStation = station.adifCode;
        _useNearestStation = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${AppStrings.stationDefaultUpdated}: ${station.name}',
          ),
          backgroundColor: AppTheme.adifTeal,
        ),
      );
    } on StationLocationException catch (error) {
      if (!mounted) return;
      final message = switch (error.failure) {
        StationLocationFailure.serviceDisabled =>
          AppStrings.stationLocationServiceDisabled,
        StationLocationFailure.permissionDenied =>
          AppStrings.stationLocationPermissionDenied,
        StationLocationFailure.permissionDeniedForever =>
          AppStrings.stationLocationPermissionDeniedForever,
        StationLocationFailure.stationNotFound =>
          AppStrings.stationNearestUnavailable,
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.stationNearestUnavailable)),
      );
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.stationNearestUnavailable)),
      );
    } finally {
      if (mounted) setState(() => _isLocatingNearest = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final onSurfaceVariant = theme.colorScheme.onSurfaceVariant;
    final stations = widget.adifRepository.getAvailableStations();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).padding.bottom + 140,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildThemeChooser(context),
          const SizedBox(height: 16),
          _buildLanguageChooser(context),
          const SizedBox(height: 16),
          if (!kIsWeb &&
              (defaultTargetPlatform == TargetPlatform.iOS ||
                  defaultTargetPlatform == TargetPlatform.android ||
                  defaultTargetPlatform == TargetPlatform.macOS)) ...[
            GlassContainer(
              padding: const EdgeInsets.all(18),
              borderRadius: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.settingsTicketReminders,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                          ),
                        ),
                      ),
                      CupertinoSwitch(
                        value: _ticketReminders,
                        activeColor: theme.colorScheme.primary,
                        onChanged: _setTicketReminders,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.settingsTicketRemindersDescription,
                    style: TextStyle(fontSize: 13, color: onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          _buildAccountCard(context),
          const SizedBox(height: 16),
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) ...[
            GlassContainer(
              padding: const EdgeInsets.all(18),
              borderRadius: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.settingsLiveActivities,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                          ),
                        ),
                      ),
                      CupertinoSwitch(
                        value: _liveActivities,
                        activeColor: theme.colorScheme.primary,
                        onChanged: (val) {
                          setState(() => _liveActivities = val);
                          _saveSettings();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.settingsLiveActivitiesDesc,
                    style: TextStyle(fontSize: 13, color: onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Section: Default Station
          GlassContainer(
            padding: const EdgeInsets.all(18),
            borderRadius: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsDefaultStation,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.settingsNearestStationDescription,
                  style: TextStyle(fontSize: 13, color: onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: CupertinoButton.filled(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    onPressed:
                        _isLocatingNearest ? null : _selectNearestStation,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isLocatingNearest)
                          const CupertinoActivityIndicator(
                            color: CupertinoColors.white,
                          )
                        else
                          const Icon(CupertinoIcons.location_fill, size: 17),
                        const SizedBox(width: 8),
                        Text(
                          _isLocatingNearest
                              ? AppStrings.stationNearestLoading
                              : AppStrings.stationNearestAction,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                StationPickerField(
                  label: AppStrings.settingsDefaultStation,
                  value: AdifStations.byCode(_defaultStation) ??
                      (stations.isNotEmpty ? stations.first : null),
                  onChanged: (station) {
                    setState(() {
                      _defaultStation = station.adifCode;
                      _useNearestStation = false;
                    });
                    _saveSettings();
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  _useNearestStation
                      ? '${AppStrings.stationIsDefault} · ${AppStrings.stationNearestAction}'
                      : AppStrings.stationCoordinatesCredit,
                  style: TextStyle(fontSize: 12, color: onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (!kIsWeb &&
              (defaultTargetPlatform == TargetPlatform.iOS ||
                  defaultTargetPlatform == TargetPlatform.android)) ...[
            GlassContainer(
              padding: const EdgeInsets.all(18),
              borderRadius: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.widgetStationTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _widgetStationOption(
                    l10n.widgetStationNearest,
                    'nearest',
                    onSurface,
                  ),
                  _widgetStationOption(
                    l10n.widgetStationDefault,
                    'default',
                    onSurface,
                  ),
                  _widgetStationOption(
                    l10n.widgetStationCustom,
                    'custom',
                    onSurface,
                  ),
                  if (_widgetStationMode == 'custom') ...[
                    const SizedBox(height: 8),
                    StationPickerField(
                      label: l10n.widgetStationCustom,
                      value: AdifStations.byCode(_widgetCustomStation) ??
                          (stations.isNotEmpty ? stations.first : null),
                      onChanged: _setWidgetCustomStation,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          GlassContainer(
            padding: const EdgeInsets.all(18),
            borderRadius: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsRealtimeSources,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: onSurface,
                  ),
                ),
                const SizedBox(height: 14),
                _sourceRow(
                  context,
                  Icons.train_rounded,
                  AppStrings.settingsAdifSources,
                  AppStrings.settingsAdifSourcesDescription,
                ),
                const SizedBox(height: 14),
                _sourceRow(
                  context,
                  Icons.cached_rounded,
                  AppStrings.settingsSupabaseCache,
                  AppStrings.settingsSupabaseCacheDescription,
                ),
                const SizedBox(height: 14),
                _sourceRow(
                  context,
                  Icons.wallet_rounded,
                  AppStrings.settingsWalletPrivacy,
                  AppStrings.settingsWalletPrivacyDescription,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // About card
          GlassContainer(
            padding: const EdgeInsets.all(18),
            borderRadius: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.appName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppStrings.settingsVersion} ${AppStrings.appVersion}',
                      style: TextStyle(fontSize: 12, color: onSurfaceVariant),
                    ),
                    Text(
                      '${AppStrings.settingsVersion} Desenvolto por @wtfroichi',
                      style: TextStyle(fontSize: 12, color: onSurfaceVariant),
                    ),
                    Text(
                      '${AppStrings.settingsVersion} Contacto: dev@rprieto.com',
                      style: TextStyle(fontSize: 12, color: onSurfaceVariant),
                    ),
                  ],
                ),
                const Icon(
                  CupertinoIcons.train_style_one,
                  color: AppTheme.adifTeal,
                  size: 24,
                ),
              ],
            ),
          ),
          const SizedBox(height: 140),
        ],
      ),
    );
  }

  Widget _widgetStationOption(String title, String value, Color color) {
    return InkWell(
      onTap: () => _setWidgetStationMode(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Radio<String>(
              value: value,
              groupValue: _widgetStationMode,
              onChanged: (selected) {
                if (selected != null) _setWidgetStationMode(selected);
              },
            ),
            Expanded(child: Text(title, style: TextStyle(color: color))),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeChooser(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final selectedId = widget.settingsService.appThemeId;
    return GlassContainer(
      padding: const EdgeInsets.all(18),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsThemeTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.settingsThemeDescription,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final palette in AppTheme.palettes)
                Semantics(
                  button: true,
                  selected: palette.id == selectedId,
                  label: palette.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => widget.settingsService.updateSettings(
                      appThemeId: palette.id,
                    ),
                    child: SizedBox(
                      width: 88,
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: palette.seedColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: palette.id == selectedId
                                    ? theme.colorScheme.onSurface
                                    : Colors.transparent,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: palette.seedColor.withValues(
                                    alpha: 0.24,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Icon(
                              palette.id == selectedId
                                  ? Icons.check_rounded
                                  : Icons.circle,
                              size: palette.id == selectedId ? 22 : 7,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            palette.label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: palette.id == selectedId
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageChooser(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final options = <String, String>{
      'system': l10n.languageSystem,
      'gl': l10n.languageGalician,
      'es': l10n.languageSpanish,
      'ca': l10n.languageCatalan,
      'eu': l10n.languageBasque,
      'pt': l10n.languagePortuguese,
    };
    return GlassContainer(
      padding: const EdgeInsets.all(18),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.languageTitle,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _preferredLanguage,
            decoration: const InputDecoration(isDense: true),
            items: options.entries
                .map((entry) => DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ))
                .toList(growable: false),
            onChanged: _setPreferredLanguage,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: widget.authSyncService,
      builder: (context, _) {
        final auth = widget.authSyncService;
        final status = auth.isSyncing
            ? AppStrings.accountSyncInProgress
            : auth.syncError != null
                ? AppStrings.accountSyncFailedStatus
                : auth.hasSynced
                    ? AppStrings.accountSyncSignedInStatus
                    : AppStrings.accountSyncPending;
        final statusColor = auth.syncError != null
            ? theme.colorScheme.error
            : AppTheme.adifTeal;

        return GlassContainer(
          padding: const EdgeInsets.all(18),
          borderRadius: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.accountSyncTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              if (!auth.isSignedIn) ...[
                Text(
                  AppStrings.accountSyncSignedOutDescription,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _showAccountAuthSheet,
                    icon: const Icon(Icons.lock_open_rounded, size: 18),
                    label: Text(l10n.accountSignInOrCreate),
                  ),
                ),
              ] else ...[
                Text(
                  auth.userEmail ?? '',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (auth.isSyncing)
                        const SizedBox.square(
                          dimension: 13,
                          child: CircularProgressIndicator(strokeWidth: 1.8),
                        )
                      else
                        Icon(
                          auth.syncError == null
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_off_outlined,
                          size: 15,
                          color: statusColor,
                        ),
                      const SizedBox(width: 6),
                      Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (auth.syncError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    auth.syncError!,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: auth.isSyncing ? null : _syncAccountNow,
                      icon: const Icon(Icons.sync_rounded, size: 17),
                      label: Text(l10n.accountSyncNow),
                    ),
                    TextButton.icon(
                      onPressed: auth.isSyncing ? null : _signOut,
                      icon: const Icon(Icons.logout_rounded, size: 17),
                      label: Text(l10n.accountSignOut),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _showAccountAuthSheet() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => AccountAuthSheet(
          authSyncService: widget.authSyncService,
        ),
      );

  Future<void> _syncAccountNow() async {
    try {
      await widget.authSyncService.syncNow();
    } on AuthSyncException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _signOut() async {
    try {
      await widget.authSyncService.signOut();
    } on AuthSyncException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Widget _sourceRow(
    BuildContext context,
    IconData icon,
    String title,
    String description,
  ) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: AppTheme.adifTeal),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
