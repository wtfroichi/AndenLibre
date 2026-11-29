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
  /// **'As miñas viaxes'**
  String get statsTitle;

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
