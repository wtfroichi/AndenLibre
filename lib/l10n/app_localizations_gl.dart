// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Galician (`gl`).
class AppLocalizationsGl extends AppLocalizations {
  AppLocalizationsGl([String locale = 'gl']) : super(locale);

  @override
  String get languageTitle => 'Idioma da aplicación';

  @override
  String get languageSystem => 'Seguir idioma do sistema';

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
  String get importScanCamera => 'Escanear código coa cámara';

  @override
  String get importScanGallery => 'Importar QR dunha imaxe';

  @override
  String get importFile => 'Importar ficheiro (PDF / PKPass)';

  @override
  String get importScanInvalid =>
      'O código non parece un billete ferroviario válido.';

  @override
  String get importScanManual =>
      'Código recoñecido. Completa os datos do billete manualmente.';

  @override
  String get walletAdd => 'Engadir a Apple Wallet';

  @override
  String get walletUnavailable =>
      'Só se pode engadir a Wallet o PKPass orixinal asinado.';

  @override
  String get wifiConnect => 'Conectar ao Wi-Fi PlayRenfe';

  @override
  String get wifiHelper =>
      'Conéctate á rede PlayRenfe ou RENFE e abre o portal de acceso.';

  @override
  String get statsTitle => 'As miñas viaxes';

  @override
  String get statsTrips => 'Viaxes';

  @override
  String get statsDistance => 'Distancia total';

  @override
  String get statsHours => 'Tempo a bordo';

  @override
  String get statsStations => 'Estacións visitadas';

  @override
  String get statsRoutes => 'Rutas máis frecuentes';

  @override
  String get statsMilestones => 'Logros ferroviarios';
}
