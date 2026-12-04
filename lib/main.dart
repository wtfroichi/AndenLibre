import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'l10n/app_localizations.dart';
import 'core/constants/app_strings.dart';
import 'core/constants/adif_stations.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/glass_container.dart';
import 'core/widgets/liquid_glass_container.dart';
import 'features/1_import/import_screen.dart';
import 'features/2_tickets/tickets_screen.dart';
import 'features/3_station_board/station_board_screen.dart';
import 'features/4_settings/settings_screen.dart';
import 'features/5_live_map/live_map_screen.dart';
import 'services/adif_live_repository.dart';
import 'services/auth_sync_service.dart';
import 'services/settings_service.dart';
import 'services/station_widget_cache.dart';
import 'services/sharing_service.dart';
import 'services/supabase_adif_repository.dart';
import 'services/ticket_repository.dart';
import 'services/ticket_activity_automation_service.dart';
import 'services/ticket_reminder_service.dart';
import 'repositories/ticket_repository.dart' as account_ticket_repository;

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
    );
  }

  final settingsService = SettingsService();
  await settingsService.init();

  await Supabase.initialize(
    url: SettingsService.supabaseUrl,
    anonKey: SettingsService.supabaseAnonKey,
  );

  final localTicketRepository = LocalTicketRepository();
  await localTicketRepository.init();
  final authSyncService = AuthSyncService(
    localRepository: localTicketRepository,
    settingsService: settingsService,
  );
  await authSyncService.initialize();
  final ticketRepo = account_ticket_repository.SyncedTicketRepository(
    localRepository: localTicketRepository,
    authSyncService: authSyncService,
  );

  final adifRepo = SupabaseAdifRepository(settingsService: settingsService);
  final ticketReminderService = TicketReminderService(
    ticketRepository: ticketRepo,
  );
  await ticketReminderService.init(
    enabled: settingsService.ticketRemindersEnabled,
  );

  runApp(AndenLibreApp(
    ticketRepository: ticketRepo,
    adifRepository: adifRepo,
    settingsService: settingsService,
    authSyncService: authSyncService,
    ticketReminderService: ticketReminderService,
  ));
}

class AndenLibreApp extends StatelessWidget {
  final TicketRepository ticketRepository;
  final AdifLiveRepository adifRepository;
  final SettingsService settingsService;
  final AuthSyncService authSyncService;
  final TicketReminderService ticketReminderService;

  const AndenLibreApp({
    super.key,
    required this.ticketRepository,
    required this.adifRepository,
    required this.settingsService,
    required this.authSyncService,
    required this.ticketReminderService,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settingsService,
      builder: (context, _) {
        final seed = AppTheme.paletteFor(settingsService.appThemeId).seedColor;
        return MaterialApp(
          scaffoldMessengerKey: rootScaffoldMessengerKey,
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          locale: settingsService.locale,
          localeResolutionCallback: (deviceLocale, supportedLocales) {
            if (settingsService.locale != null) return settingsService.locale;
            for (final locale in supportedLocales) {
              if (locale.languageCode == deviceLocale?.languageCode) {
                return locale;
              }
            }
            return const Locale('gl');
          },
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          themeMode: ThemeMode.system,
          theme: AppTheme.lightThemeFor(seed),
          darkTheme: AppTheme.darkThemeFor(seed),
          builder: (context, child) => CupertinoTheme(
            data: CupertinoThemeData(
              brightness: Theme.of(context).brightness,
              primaryColor: seed,
              scaffoldBackgroundColor:
                  Theme.of(context).scaffoldBackgroundColor,
            ),
            child: child ?? const SizedBox.shrink(),
          ),
          home: MainNavigationShell(
            ticketRepository: ticketRepository,
            adifRepository: adifRepository,
            settingsService: settingsService,
            authSyncService: authSyncService,
            ticketReminderService: ticketReminderService,
          ),
        );
      },
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  final TicketRepository ticketRepository;
  final AdifLiveRepository adifRepository;
  final SettingsService settingsService;
  final AuthSyncService authSyncService;
  final TicketReminderService ticketReminderService;

  const MainNavigationShell({
    super.key,
    required this.ticketRepository,
    required this.adifRepository,
    required this.settingsService,
    required this.authSyncService,
    required this.ticketReminderService,
  });

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;
  late final SharingService _sharingService;
  late final TicketActivityAutomationService _activityAutomation;
  bool _wasSignedIn = false;
  final GlobalKey<TicketsScreenState> _ticketsScreenKey =
      GlobalKey<TicketsScreenState>();

  @override
  void initState() {
    super.initState();
    widget.settingsService.addListener(_onSettingsChanged);
    _wasSignedIn = widget.authSyncService.isSignedIn;
    widget.authSyncService.addListener(_onAuthChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final station =
          AdifStations.byCode(widget.settingsService.defaultStationCode);
      if (station != null) StationWidgetCache.updateDefaultStation(station);
    });
    _sharingService = SharingService(
      ticketRepository: widget.ticketRepository,
      onOpenTicket: _openTicket,
      onTicketImported: () {
        if (mounted) {
          setState(() => _currentIndex = 1);
          rootScaffoldMessengerKey.currentState?.showSnackBar(
            const SnackBar(content: Text(AppStrings.importSuccess)),
          );
        }
      },
      onImportError: (message) {
        rootScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(message)),
        );
      },
    );
    _sharingService.init();
    _activityAutomation = TicketActivityAutomationService(
      ticketRepository: widget.ticketRepository,
      settingsService: widget.settingsService,
    )..start();
  }

  void _openTicket(String ticketId) {
    if (!mounted) return;
    setState(() => _currentIndex = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ticketsScreenKey.currentState?.openTicketById(ticketId);
    });
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  void _onAuthChanged() {
    if (!mounted) return;
    if (widget.authSyncService.consumeAuthLinkConfirmation()) {
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text(AppStrings.accountSessionVerified)),
      );
    }
    final signedIn = widget.authSyncService.isSignedIn;
    setState(() {
      if (signedIn && !_wasSignedIn) _currentIndex = 0;
      _wasSignedIn = signedIn;
    });
  }

  @override
  void dispose() {
    widget.settingsService.removeListener(_onSettingsChanged);
    widget.authSyncService.removeListener(_onAuthChanged);
    _sharingService.dispose();
    _activityAutomation.dispose();
    widget.ticketReminderService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = AppTheme.isDark(context);
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final overlayStyle = isAndroid
        ? SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                isDark ? Brightness.light : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness:
                isDark ? Brightness.light : Brightness.dark,
            systemNavigationBarContrastEnforced: false,
          )
        : isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: AppTheme.getBackgroundColor(context),
        extendBody: true,
        extendBodyBehindAppBar: false,
        appBar: AppBar(
          centerTitle: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS,
          toolbarHeight: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
              ? 44
              : null,
          systemOverlayStyle: overlayStyle,
          title: Text([
            l10n.titleImport,
            l10n.titleTickets,
            l10n.titleStations,
            l10n.titleMap,
            l10n.titleSettings,
          ][_currentIndex]),
        ),
        body: LayoutBuilder(builder: (context, constraints) {
          final isWideWeb = kIsWeb && constraints.maxWidth >= 900;
          final isIPadLayout = !kIsWeb &&
              defaultTargetPlatform == TargetPlatform.iOS &&
              constraints.maxWidth >= 700;
          final isMacOSLayout =
              !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;
          final isDesktopNavigation = isWideWeb || isMacOSLayout;
          final ticketsScreen = TicketsScreen(
            key: _ticketsScreenKey,
            ticketRepository: widget.ticketRepository,
          );
          final tabs = IndexedStack(
            index: _currentIndex,
            children: [
              ImportScreen(
                ticketRepository: widget.ticketRepository,
                adifRepository: widget.adifRepository,
                onTicketImported: () => setState(() => _currentIndex = 1),
                onShowDepartures: () => setState(() => _currentIndex = 2),
                onShowPastTrips: () {
                  setState(() => _currentIndex = 1);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _ticketsScreenKey.currentState?.openPastTrips();
                  });
                },
                defaultStationCode: widget.settingsService.defaultStationCode,
              ),
              ticketsScreen,
              StationBoardScreen(
                adifRepository: widget.adifRepository,
                settingsService: widget.settingsService,
                initialStationCode: widget.settingsService.defaultStationCode,
              ),
              LiveMapScreen(isVisible: _currentIndex == 3),
              SettingsScreen(
                settingsService: widget.settingsService,
                adifRepository: widget.adifRepository,
                authSyncService: widget.authSyncService,
                ticketReminderService: widget.ticketReminderService,
              ),
            ],
          );

          return DecoratedBox(
            decoration:
                BoxDecoration(color: AppTheme.getBackgroundColor(context)),
            child: isDesktopNavigation
                ? Column(
                    children: [
                      Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1440),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              24,
                              12,
                              24,
                              12,
                            ),
                            child: GlassContainer(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              borderRadius: 24,
                              child: Row(
                                children: [
                                  _buildNavItem(
                                    0,
                                    CupertinoIcons.house_fill,
                                    l10n.navHome,
                                    isDark,
                                  ),
                                  _buildNavItem(
                                    1,
                                    CupertinoIcons.ticket_fill,
                                    l10n.navTickets,
                                    isDark,
                                  ),
                                  _buildNavItem(
                                    2,
                                    CupertinoIcons.train_style_one,
                                    l10n.navStations,
                                    isDark,
                                  ),
                                  _buildNavItem(
                                    3,
                                    CupertinoIcons.map_fill,
                                    l10n.navMap,
                                    isDark,
                                  ),
                                  _buildNavItem(
                                    4,
                                    CupertinoIcons.gear_alt_fill,
                                    l10n.navSettings,
                                    isDark,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1440),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                              child: tabs,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : isIPadLayout
                    ? Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                              top: 12,
                            ),
                            child: NavigationRail(
                              selectedIndex: _currentIndex,
                              onDestinationSelected: (index) =>
                                  setState(() => _currentIndex = index),
                              extended:
                                  isMacOSLayout && constraints.maxWidth >= 1100,
                              labelType:
                                  isMacOSLayout && constraints.maxWidth >= 1100
                                      ? NavigationRailLabelType.none
                                      : NavigationRailLabelType.all,
                              minExtendedWidth: 190,
                              destinations: [
                                NavigationRailDestination(
                                  icon: const Icon(Icons.home_outlined),
                                  selectedIcon: const Icon(Icons.home),
                                  label: Text(l10n.navHome),
                                ),
                                NavigationRailDestination(
                                  icon: const Icon(
                                      Icons.confirmation_number_outlined),
                                  selectedIcon:
                                      const Icon(Icons.confirmation_number),
                                  label: Text(l10n.navTickets),
                                ),
                                NavigationRailDestination(
                                  icon: const Icon(Icons.train_outlined),
                                  selectedIcon: const Icon(Icons.train),
                                  label: Text(l10n.navStations),
                                ),
                                NavigationRailDestination(
                                  icon: const Icon(Icons.map_outlined),
                                  selectedIcon: const Icon(Icons.map_rounded),
                                  label: Text(l10n.navMap),
                                ),
                                NavigationRailDestination(
                                  icon: const Icon(Icons.settings_outlined),
                                  selectedIcon: const Icon(Icons.settings),
                                  label: Text(l10n.navSettings),
                                ),
                              ],
                            ),
                          ),
                          const VerticalDivider(width: 1),
                          Expanded(
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 1500),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    24,
                                    12,
                                    24,
                                    0,
                                  ),
                                  child: tabs,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: tabs,
                      ),
          );
        }),
        bottomNavigationBar: (kIsWeb &&
                    MediaQuery.sizeOf(context).width >= 900) ||
                (!kIsWeb &&
                    (defaultTargetPlatform == TargetPlatform.macOS ||
                        (defaultTargetPlatform == TargetPlatform.iOS &&
                            MediaQuery.sizeOf(context).width >= 700)))
            ? null
            : !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
                ? SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
                      child: LiquidGlassContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        borderRadius: 40,
                        blurSigma: 18,
                        child: Row(
                          children: [
                            _buildNavItem(
                              0,
                              CupertinoIcons.house_fill,
                              l10n.navHome,
                              isDark,
                            ),
                            _buildNavItem(
                              1,
                              CupertinoIcons.ticket_fill,
                              l10n.navTickets,
                              isDark,
                            ),
                            _buildNavItem(
                              2,
                              CupertinoIcons.train_style_one,
                              l10n.navStations,
                              isDark,
                            ),
                            _buildNavItem(
                              3,
                              CupertinoIcons.map_fill,
                              l10n.navMap,
                              isDark,
                            ),
                            _buildNavItem(
                              4,
                              CupertinoIcons.gear_alt_fill,
                              l10n.navSettings,
                              isDark,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
                    ? SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: GlassContainer(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            borderRadius: 36,
                            backgroundColor: isDark
                                ? const Color(0xF0161E29)
                                : const Color(0xF5FFFFFF),
                            borderColor: isDark
                                ? AppTheme.darkCardBorder
                                : AppTheme.lightCardBorder,
                            child: Row(
                              children: [
                                _buildNavItem(0, Icons.home_rounded,
                                    l10n.navHome, isDark),
                                _buildNavItem(
                                    1,
                                    Icons.confirmation_number_rounded,
                                    l10n.navTickets,
                                    isDark),
                                _buildNavItem(2, Icons.train_rounded,
                                    l10n.navStations, isDark),
                                _buildNavItem(
                                    3, Icons.map_rounded, l10n.navMap, isDark),
                                _buildNavItem(4, Icons.settings_rounded,
                                    l10n.navSettings, isDark),
                              ],
                            ),
                          ),
                        ),
                      )
                    : NavigationBar(
                        selectedIndex: _currentIndex,
                        onDestinationSelected: (index) =>
                            setState(() => _currentIndex = index),
                        destinations: [
                          NavigationDestination(
                            icon: const Icon(Icons.home_outlined),
                            selectedIcon: const Icon(Icons.home),
                            label: l10n.navHome,
                          ),
                          NavigationDestination(
                            icon:
                                const Icon(Icons.confirmation_number_outlined),
                            selectedIcon: const Icon(Icons.confirmation_number),
                            label: l10n.navTickets,
                          ),
                          NavigationDestination(
                            icon: const Icon(Icons.train_outlined),
                            selectedIcon: const Icon(Icons.train),
                            label: l10n.navStations,
                          ),
                          NavigationDestination(
                            icon: const Icon(Icons.map_outlined),
                            selectedIcon: const Icon(Icons.map_rounded),
                            label: l10n.navMap,
                          ),
                          NavigationDestination(
                            icon: const Icon(Icons.settings_outlined),
                            selectedIcon: const Icon(Icons.settings),
                            label: l10n.navSettings,
                          ),
                        ],
                      ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, bool isDark) {
    final selected = _currentIndex == index;
    final activeColor = Theme.of(context).colorScheme.primary;
    final inactiveColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 54),
          onPressed: () => setState(() => _currentIndex = index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: selected
                  ? Colors.white.withValues(alpha: isDark ? 0.16 : 0.48)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(28),
              border: selected
                  ? Border.all(
                      color: Colors.white.withValues(
                        alpha: isDark ? 0.24 : 0.72,
                      ),
                    )
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon,
                    size: 19, color: selected ? activeColor : inactiveColor),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? activeColor : inactiveColor,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
