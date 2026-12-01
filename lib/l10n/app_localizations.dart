import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ca.dart';
import 'app_localizations_es.dart';
import 'app_localizations_eu.dart';
import 'app_localizations_gl.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ca'),
    Locale('es'),
    Locale('eu'),
    Locale('gl'),
    Locale('pt')
  ];

  /// No description provided for @languageTitle.
  ///
  /// In gl, this message translates to:
  /// **'Idioma da aplicación'**
  String get languageTitle;

  /// No description provided for @navHome.
  ///
  /// In gl, this message translates to:
  /// **'Inicio'**
  String get navHome;

  /// No description provided for @navTickets.
  ///
  /// In gl, this message translates to:
  /// **'Billetes'**
  String get navTickets;

  /// No description provided for @navStations.
  ///
  /// In gl, this message translates to:
  /// **'Tempo real'**
  String get navStations;

  /// No description provided for @navMap.
  ///
  /// In gl, this message translates to:
  /// **'Mapa'**
  String get navMap;

  /// No description provided for @navSettings.
  ///
  /// In gl, this message translates to:
  /// **'Axustes'**
  String get navSettings;

  /// No description provided for @titleImport.
  ///
  /// In gl, this message translates to:
  /// **'Importar billete'**
  String get titleImport;

  /// No description provided for @titleTickets.
  ///
  /// In gl, this message translates to:
  /// **'As miñas viaxes'**
  String get titleTickets;

  /// No description provided for @titleStations.
  ///
  /// In gl, this message translates to:
  /// **'Tempo real'**
  String get titleStations;

  /// No description provided for @titleMap.
  ///
  /// In gl, this message translates to:
  /// **'Mapa'**
  String get titleMap;

  /// No description provided for @titleSettings.
  ///
  /// In gl, this message translates to:
  /// **'Axustes'**
  String get titleSettings;

  /// No description provided for @homeGreeting.
  ///
  /// In gl, this message translates to:
  /// **'Ola, onde viaxas hoxe?'**
  String get homeGreeting;

  /// No description provided for @homeWelcome.
  ///
  /// In gl, this message translates to:
  /// **'Benvido a AndénLibre'**
  String get homeWelcome;

  /// No description provided for @homeUpcomingTrip.
  ///
  /// In gl, this message translates to:
  /// **'A túa próxima viaxe'**
  String get homeUpcomingTrip;

  /// No description provided for @homeDepartureIn.
  ///
  /// In gl, this message translates to:
  /// **'Saída en'**
  String get homeDepartureIn;

  /// No description provided for @homeAddTicket.
  ///
  /// In gl, this message translates to:
  /// **'Engadir billete'**
  String get homeAddTicket;

  /// No description provided for @homeAddTicketHint.
  ///
  /// In gl, this message translates to:
  /// **'Escolle como queres engadir o billete.'**
  String get homeAddTicketHint;

  /// No description provided for @ticketsUpcoming.
  ///
  /// In gl, this message translates to:
  /// **'Viaxes vindeiras'**
  String get ticketsUpcoming;

  /// No description provided for @ticketsPast.
  ///
  /// In gl, this message translates to:
  /// **'Viaxes pasadas'**
  String get ticketsPast;

  /// No description provided for @ticketsAllDates.
  ///
  /// In gl, this message translates to:
  /// **'Todas as datas'**
  String get ticketsAllDates;

  /// No description provided for @ticketsThisMonth.
  ///
  /// In gl, this message translates to:
  /// **'Este mes'**
  String get ticketsThisMonth;

  /// No description provided for @ticketsChooseDate.
  ///
  /// In gl, this message translates to:
  /// **'Escoller data'**
  String get ticketsChooseDate;

  /// No description provided for @ticketsEmpty.
  ///
  /// In gl, this message translates to:
  /// **'Aínda non tes billetes'**
  String get ticketsEmpty;

  /// No description provided for @ticketsEmptySub.
  ///
  /// In gl, this message translates to:
  /// **'Engade un billete para telo sempre a man.'**
  String get ticketsEmptySub;

  /// No description provided for @ticketsNoFilteredTrips.
  ///
  /// In gl, this message translates to:
  /// **'Non hai viaxes para este filtro.'**
  String get ticketsNoFilteredTrips;

  /// No description provided for @settingsThemeTitle.
  ///
  /// In gl, this message translates to:
  /// **'Tema da aplicación'**
  String get settingsThemeTitle;

  /// No description provided for @settingsThemeDescription.
  ///
  /// In gl, this message translates to:
  /// **'Escolle o aspecto global da aplicación.'**
  String get settingsThemeDescription;

  /// No description provided for @settingsTicketReminders.
  ///
  /// In gl, this message translates to:
  /// **'Recordatorios dos billetes'**
  String get settingsTicketReminders;

  /// No description provided for @settingsLiveActivities.
  ///
  /// In gl, this message translates to:
  /// **'Actividades en directo'**
  String get settingsLiveActivities;

  /// No description provided for @settingsDefaultStation.
  ///
  /// In gl, this message translates to:
  /// **'Estación predeterminada'**
  String get settingsDefaultStation;

  /// No description provided for @settingsRealtimeSources.
  ///
  /// In gl, this message translates to:
  /// **'Fontes de datos en tempo real'**
  String get settingsRealtimeSources;

  /// No description provided for @accountSyncTitle.
  ///
  /// In gl, this message translates to:
  /// **'Sincronización da conta'**
  String get accountSyncTitle;

  /// No description provided for @accountSignInOrCreate.
  ///
  /// In gl, this message translates to:
  /// **'Iniciar sesión ou crear conta'**
  String get accountSignInOrCreate;

  /// No description provided for @accountSyncNow.
  ///
  /// In gl, this message translates to:
  /// **'Sincronizar agora'**
  String get accountSyncNow;

  /// No description provided for @accountSignOut.
  ///
  /// In gl, this message translates to:
  /// **'Pechar sesión'**
  String get accountSignOut;

  /// No description provided for @languageSystem.
  ///
  /// In gl, this message translates to:
  /// **'Seguir idioma do sistema'**
  String get languageSystem;

  /// No description provided for @languageGalician.
  ///
  /// In gl, this message translates to:
  /// **'Galego'**
  String get languageGalician;

  /// No description provided for @languageSpanish.
  ///
  /// In gl, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @languageCatalan.
  ///
  /// In gl, this message translates to:
  /// **'Català'**
  String get languageCatalan;

  /// No description provided for @languageBasque.
  ///
  /// In gl, this message translates to:
  /// **'Euskara'**
  String get languageBasque;

  /// No description provided for @languagePortuguese.
  ///
  /// In gl, this message translates to:
  /// **'Português'**
  String get languagePortuguese;

  /// No description provided for @importScanCamera.
  ///
  /// In gl, this message translates to:
  /// **'Escanear código coa cámara'**
  String get importScanCamera;

  /// No description provided for @importScanGallery.
  ///
  /// In gl, this message translates to:
  /// **'Importar QR dunha imaxe'**
  String get importScanGallery;

  /// No description provided for @importFile.
  ///
  /// In gl, this message translates to:
  /// **'Importar ficheiro (PDF / PKPass)'**
  String get importFile;

  /// No description provided for @importScanInvalid.
  ///
  /// In gl, this message translates to:
  /// **'O código non parece un billete ferroviario válido.'**
  String get importScanInvalid;

  /// No description provided for @importScanManual.
  ///
  /// In gl, this message translates to:
  /// **'Código recoñecido. Completa os datos do billete manualmente.'**
  String get importScanManual;

  /// No description provided for @walletAdd.
  ///
  /// In gl, this message translates to:
  /// **'Engadir a Apple Wallet'**
  String get walletAdd;

  /// No description provided for @walletUnavailable.
  ///
  /// In gl, this message translates to:
  /// **'Só se pode engadir a Wallet o PKPass orixinal asinado.'**
  String get walletUnavailable;

  /// No description provided for @wifiConnect.
  ///
  /// In gl, this message translates to:
  /// **'Conectar ao Wi-Fi PlayRenfe'**
  String get wifiConnect;

  /// No description provided for @wifiHelper.
  ///
  /// In gl, this message translates to:
  /// **'Conéctate á rede PlayRenfe ou RENFE e abre o portal de acceso.'**
  String get wifiHelper;

  /// No description provided for @statsTitle.
  ///
  /// In gl, this message translates to:
  /// **'Histórico'**
  String get statsTitle;

  /// No description provided for @historyEmpty.
  ///
  /// In gl, this message translates to:
  /// **'Aínda non tes viaxes pasadas.'**
  String get historyEmpty;

  /// No description provided for @statsTrips.
  ///
  /// In gl, this message translates to:
  /// **'Viaxes'**
  String get statsTrips;

  /// No description provided for @statsDistance.
  ///
  /// In gl, this message translates to:
  /// **'Distancia total'**
  String get statsDistance;

  /// No description provided for @statsHours.
  ///
  /// In gl, this message translates to:
  /// **'Tempo a bordo'**
  String get statsHours;

  /// No description provided for @statsStations.
  ///
  /// In gl, this message translates to:
  /// **'Estacións visitadas'**
  String get statsStations;

  /// No description provided for @statsRoutes.
  ///
  /// In gl, this message translates to:
  /// **'Rutas máis frecuentes'**
  String get statsRoutes;

  /// No description provided for @statsMilestones.
  ///
  /// In gl, this message translates to:
  /// **'Logros ferroviarios'**
  String get statsMilestones;

  /// No description provided for @widgetStationTitle.
  ///
  /// In gl, this message translates to:
  /// **'Estación do widget da pantalla de inicio'**
  String get widgetStationTitle;

  /// No description provided for @widgetStationNearest.
  ///
  /// In gl, this message translates to:
  /// **'Estación máis próxima'**
  String get widgetStationNearest;

  /// No description provided for @widgetStationDefault.
  ///
  /// In gl, this message translates to:
  /// **'Estación predeterminada da aplicación'**
  String get widgetStationDefault;

  /// No description provided for @widgetStationCustom.
  ///
  /// In gl, this message translates to:
  /// **'Outra estación específica'**
  String get widgetStationCustom;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ca', 'es', 'eu', 'gl', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ca':
      return AppLocalizationsCa();
    case 'es':
      return AppLocalizationsEs();
    case 'eu':
      return AppLocalizationsEu();
    case 'gl':
      return AppLocalizationsGl();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
