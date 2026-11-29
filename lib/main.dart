import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'l10n/app_localizations.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/glass_container.dart';
import 'core/widgets/liquid_glass_container.dart';
import 'features/1_import/import_screen.dart';
import 'features/2_tickets/tickets_screen.dart';
import 'features/3_station_board/station_board_screen.dart';
import 'features/4_settings/settings_screen.dart';
import 'features/5_live_map/live_map_screen.dart';
import 'features/6_stats/travel_stats_screen.dart';
import 'services/adif_live_repository.dart';
import 'services/auth_sync_service.dart';
import 'services/settings_service.dart';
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
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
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
  final GlobalKey<TicketsScreenState> _ticketsScreenKey =
      GlobalKey<TicketsScreenState>();

  static const List<String> _tabTitles = [
    AppStrings.importTitle,
    AppStrings.ticketsTitle,
    AppStrings.stationsTitle,
    AppStrings.mapTitle,
    'As miñas viaxes',
    AppStrings.settingsTitle,
  ];

  @override
  void initState() {
    super.initState();
    widget.settingsService.addListener(_onSettingsChanged);
    _sharingService = SharingService(
      ticketRepository: widget.ticketRepository,
      onOpenTicket: _openTicket,
      onTicketImported: () {
        if (mounted) {
          setState(() => _currentIndex = 1);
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

  @override
  void dispose() {
    widget.settingsService.removeListener(_onSettingsChanged);
    _sharingService.dispose();
    _activityAutomation.dispose();
    widget.ticketReminderService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final overlayStyle =
        isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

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
          title: Text(
            _tabTitles[_currentIndex],
          ),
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
                defaultStationCode: widget.settingsService.defaultStationCode,
              ),
              ticketsScreen,
              StationBoardScreen(
                adifRepository: widget.adifRepository,
                settingsService: widget.settingsService,
                initialStationCode: widget.settingsService.defaultStationCode,
              ),
              LiveMapScreen(isVisible: _currentIndex == 3),
              TravelStatsScreen(repository: widget.ticketRepository),
              SettingsScreen(
                settingsService: widget.settingsService,
                adifRepository: widget.adifRepository,
                authSyncService: widget.authSyncService,
                ticketReminderService: widget.ticketReminderService,
              ),
            ],
          );

          return DecoratedBox(
            decoration: BoxDecoration(
              color: AppTheme.getBackgroundColor(context),
              gradient: RadialGradient(
                center: const Alignment(-0.85, -0.8),
                radius: 1.2,
                colors: isDark
                    ? [
                        Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.10),
                        AppTheme.darkBackground,
                      ]
                    : [
                        Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.08),
                        AppTheme.lightBackground,
                      ],
              ),
            ),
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
                                    AppStrings.navHome,
                                    isDark,
                                  ),
                                  _buildNavItem(
                                    1,
                                    CupertinoIcons.ticket_fill,
                                    AppStrings.navTickets,
                                    isDark,
                                  ),
                                  _buildNavItem(
                                    2,
                                    CupertinoIcons.train_style_one,
                                    AppStrings.navStations,
                                    isDark,
                                  ),
                                  _buildNavItem(
                                    3,
                                    CupertinoIcons.map_fill,
                                    AppStrings.navMap,
                                    isDark,
                                  ),
                                  _buildNavItem(
                                    4,
                                    CupertinoIcons.chart_bar_fill,
                                    AppStrings.navStats,
                                    isDark,
                                  ),
                                  _buildNavItem(
                                    5,
                                    CupertinoIcons.gear_alt_fill,
                                    AppStrings.navSettings,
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
                              destinations: const [
                                NavigationRailDestination(
                                  icon: Icon(Icons.home_outlined),
                                  selectedIcon: Icon(Icons.home),
                                  label: Text(AppStrings.navHome),
                                ),
                                NavigationRailDestination(
                                  icon:
                                      Icon(Icons.confirmation_number_outlined),
                                  selectedIcon: Icon(Icons.confirmation_number),
                                  label: Text(AppStrings.navTickets),
                                ),
                                NavigationRailDestination(
                                  icon: Icon(Icons.train_outlined),
                                  selectedIcon: Icon(Icons.train),
                                  label: Text(AppStrings.navStations),
                                ),
                                NavigationRailDestination(
                                  icon: Icon(Icons.map_outlined),
                                  selectedIcon: Icon(Icons.map_rounded),
                                  label: Text(AppStrings.navMap),
                                ),
                                NavigationRailDestination(
                                  icon: Icon(Icons.insights_outlined),
                                  selectedIcon: Icon(Icons.insights),
                                  label: Text(AppStrings.navStats),
                                ),
                                NavigationRailDestination(
                                  icon: Icon(Icons.settings_outlined),
                                  selectedIcon: Icon(Icons.settings),
                                  label: Text(AppStrings.navSettings),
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
        bottomNavigationBar:
            (kIsWeb && MediaQuery.sizeOf(context).width >= 900) ||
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
                            blurSigma: 28,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.09)
                                : Colors.white.withValues(alpha: 0.62),
                            borderColor: isDark
                                ? const Color(0xFF2B394A)
                                : const Color(0xFFD0D9E2),
                            child: Row(
                              children: [
                                _buildNavItem(
                                  0,
                                  CupertinoIcons.house_fill,
                                  AppStrings.navHome,
                                  isDark,
                                ),
                                _buildNavItem(
                                  1,
                                  CupertinoIcons.ticket_fill,
                                  AppStrings.navTickets,
                                  isDark,
                                ),
                                _buildNavItem(
                                  2,
                                  CupertinoIcons.train_style_one,
                                  AppStrings.navStations,
                                  isDark,
                                ),
                                _buildNavItem(
                                  3,
                                  CupertinoIcons.map_fill,
                                  AppStrings.navMap,
                                  isDark,
                                ),
                                _buildNavItem(
                                  4,
                                  CupertinoIcons.gear_alt_fill,
                                  AppStrings.navSettings,
                                  isDark,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : NavigationBar(
                        selectedIndex: _currentIndex,
                        onDestinationSelected: (index) =>
                            setState(() => _currentIndex = index),
                        destinations: const [
                          NavigationDestination(
                            icon: Icon(Icons.home_outlined),
                            selectedIcon: Icon(Icons.home),
                            label: AppStrings.navHome,
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.confirmation_number_outlined),
                            selectedIcon: Icon(Icons.confirmation_number),
                            label: AppStrings.navTickets,
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.train_outlined),
                            selectedIcon: Icon(Icons.train),
                            label: AppStrings.navStations,
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.map_outlined),
                            selectedIcon: Icon(Icons.map_rounded),
                            label: AppStrings.navMap,
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.insights_outlined),
                            selectedIcon: Icon(Icons.insights),
                            label: AppStrings.navStats,
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.settings_outlined),
                            selectedIcon: Icon(Icons.settings),
                            label: AppStrings.navSettings,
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
