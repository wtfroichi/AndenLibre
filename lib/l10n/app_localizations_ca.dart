// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Catalan Valencian (`ca`).
class AppLocalizationsCa extends AppLocalizations {
  AppLocalizationsCa([String locale = 'ca']) : super(locale);

  @override
  String get languageTitle => 'Idioma de l\'aplicació';

  @override
  String get languageSystem => 'Segueix l\'idioma del sistema';

  @override
  String get languageGalician => 'Galego';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageCatalan => 'Català';

  @override
  String get languageBasque => 'Euskara';

  @override
  String get languagePortuguese => 'Português';

  @override
  String get importScanCamera => 'Escaneja el codi amb la càmera';

  @override
  String get importScanGallery => 'Importa el QR d\'una imatge';

  @override
  String get importFile => 'Importa un fitxer (PDF / PKPass)';

  @override
  String get importScanInvalid =>
      'El codi no sembla un bitllet ferroviari vàlid.';

  @override
  String get importScanManual =>
      'Codi reconegut. Completa les dades del bitllet manualment.';

  @override
  String get walletAdd => 'Afegeix a Apple Wallet';

  @override
  String get walletUnavailable =>
      'Només es pot afegir a Wallet el PKPass original signat.';

  @override
  String get wifiConnect => 'Connecta\'t al Wi-Fi PlayRenfe';

  @override
  String get wifiHelper =>
      'Connecta\'t a la xarxa PlayRenfe o RENFE i obre el portal d\'accés.';

  @override
  String get statsTitle => 'Els meus viatges';

  @override
  String get statsTrips => 'Viatges';

  @override
  String get statsDistance => 'Distància total';

  @override
  String get statsHours => 'Temps a bord';

  @override
  String get statsStations => 'Estacions visitades';

  @override
  String get statsRoutes => 'Rutes més freqüents';

  @override
  String get statsMilestones => 'Fites ferroviàries';
}
