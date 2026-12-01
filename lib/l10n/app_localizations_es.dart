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
  String get navHome => 'Inicio';

  @override
  String get navTickets => 'Billetes';

  @override
  String get navStations => 'En directo';

  @override
  String get navMap => 'Mapa';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get titleImport => 'Importar billete';

  @override
  String get titleTickets => 'Mis viajes';

  @override
  String get titleStations => 'En directo';

  @override
  String get titleMap => 'Mapa';

  @override
  String get titleSettings => 'Ajustes';

  @override
  String get homeGreeting => 'Hola, ¿a dónde viajas hoy?';

  @override
  String get homeWelcome => 'Te damos la bienvenida a AndénLibre';

  @override
  String get homeUpcomingTrip => 'Tu próximo viaje';

  @override
  String get homeDepartureIn => 'Salida en';

  @override
  String get homeAddTicket => 'Añadir billete';

  @override
  String get homeAddTicketHint => 'Elige cómo quieres añadir el billete.';

  @override
  String get ticketsUpcoming => 'Viajes próximos';

  @override
  String get ticketsPast => 'Viajes pasados';

  @override
  String get ticketsAllDates => 'Todas las fechas';

  @override
  String get ticketsThisMonth => 'Este mes';

  @override
  String get ticketsChooseDate => 'Elegir fecha';

  @override
  String get ticketsEmpty => 'Aún no tienes billetes';

  @override
  String get ticketsEmptySub => 'Añade un billete para tenerlo siempre a mano.';

  @override
  String get ticketsNoFilteredTrips => 'No hay viajes para este filtro.';

  @override
  String get settingsThemeTitle => 'Tema de la aplicación';

  @override
  String get settingsThemeDescription =>
      'Elige el aspecto global de la aplicación.';

  @override
  String get settingsTicketReminders => 'Recordatorios de billetes';

  @override
  String get settingsLiveActivities => 'Actividades en directo';

  @override
  String get settingsDefaultStation => 'Estación predeterminada';

  @override
  String get settingsRealtimeSources => 'Fuentes de datos en directo';

  @override
  String get accountSyncTitle => 'Sincronización de la cuenta';

  @override
  String get accountSignInOrCreate => 'Iniciar sesión o crear cuenta';

  @override
  String get accountSyncNow => 'Sincronizar ahora';

  @override
  String get accountSignOut => 'Cerrar sesión';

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
  String get statsTitle => 'Historial de viajes';

  @override
  String get historyEmpty => 'Aún no tienes viajes pasados.';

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

  @override
  String get widgetStationTitle =>
      'Estación del widget de la pantalla de inicio';

  @override
  String get widgetStationNearest => 'Estación más cercana';

  @override
  String get widgetStationDefault => 'Estación predeterminada de la aplicación';

  @override
  String get widgetStationCustom => 'Otra estación específica';
}
