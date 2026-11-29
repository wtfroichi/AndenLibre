// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get languageTitle => 'Idioma de la aplicación';

  @override
  String get languageSystem => 'Seguir idioma del sistema';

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
  String get importScanCamera => 'Escanear código con la cámara';

  @override
  String get importScanGallery => 'Importar QR de una imagen';

  @override
  String get importFile => 'Importar archivo (PDF / PKPass)';

  @override
  String get importScanInvalid =>
      'El código no parece un billete ferroviario válido.';

  @override
  String get importScanManual =>
      'Código reconocido. Completa los datos del billete manualmente.';

  @override
  String get walletAdd => 'Añadir a Apple Wallet';

  @override
  String get walletUnavailable =>
      'Solo se puede añadir a Wallet el PKPass original firmado.';

  @override
  String get wifiConnect => 'Conectar al Wi-Fi PlayRenfe';

  @override
  String get wifiHelper =>
      'Conéctate a la red PlayRenfe o RENFE y abre el portal de acceso.';

  @override
  String get statsTitle => 'Mis viajes';

  @override
  String get statsTrips => 'Viajes';

  @override
  String get statsDistance => 'Distancia total';

  @override
  String get statsHours => 'Tiempo a bordo';

  @override
  String get statsStations => 'Estaciones visitadas';

  @override
  String get statsRoutes => 'Rutas más frecuentes';

  @override
  String get statsMilestones => 'Logros ferroviarios';
}
