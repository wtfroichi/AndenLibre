// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Basque (`eu`).
class AppLocalizationsEu extends AppLocalizations {
  AppLocalizationsEu([String locale = 'eu']) : super(locale);

  @override
  String get languageTitle => 'Aplikazioaren hizkuntza';

  @override
  String get languageSystem => 'Jarraitu sistemaren hizkuntza';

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
  String get importScanCamera => 'Eskaneatu kodea kamerarekin';

  @override
  String get importScanGallery => 'Inportatu irudiko QR kodea';

  @override
  String get importFile => 'Inportatu fitxategia (PDF / PKPass)';

  @override
  String get importScanInvalid =>
      'Kodea ez dirudi tren-txartel baliozkoa denik.';

  @override
  String get importScanManual =>
      'Kodea ezagututa. Osatu txartelaren datuak eskuz.';

  @override
  String get walletAdd => 'Gehitu Apple Wallet-era';

  @override
  String get walletUnavailable =>
      'Jatorrizko PKPass sinatua soilik gehi daiteke Wallet-era.';

  @override
  String get wifiConnect => 'Konektatu PlayRenfe Wi-Fi-ra';

  @override
  String get wifiHelper =>
      'Konektatu PlayRenfe edo RENFE sarera eta ireki sarbide-ataria.';

  @override
  String get statsTitle => 'Nire bidaiak';

  @override
  String get statsTrips => 'Bidaiak';

  @override
  String get statsDistance => 'Distantzia guztira';

  @override
  String get statsHours => 'Denbora trenean';

  @override
  String get statsStations => 'Bisitatutako geltokiak';

  @override
  String get statsRoutes => 'Ibilbide ohikoenak';

  @override
  String get statsMilestones => 'Trenbide lorpenak';
}
