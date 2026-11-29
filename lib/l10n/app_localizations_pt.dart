// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get languageTitle => 'Idioma da aplicação';

  @override
  String get languageSystem => 'Seguir o idioma do sistema';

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
  String get importScanCamera => 'Ler código com a câmara';

  @override
  String get importScanGallery => 'Importar QR de uma imagem';

  @override
  String get importFile => 'Importar ficheiro (PDF / PKPass)';

  @override
  String get importScanInvalid =>
      'O código não parece um bilhete ferroviário válido.';

  @override
  String get importScanManual =>
      'Código reconhecido. Preencha os dados do bilhete manualmente.';

  @override
  String get walletAdd => 'Adicionar ao Apple Wallet';

  @override
  String get walletUnavailable =>
      'Só é possível adicionar ao Wallet o PKPass original assinado.';

  @override
  String get wifiConnect => 'Ligar ao Wi-Fi PlayRenfe';

  @override
  String get wifiHelper =>
      'Ligue-se à rede PlayRenfe ou RENFE e abra o portal de acesso.';

  @override
  String get statsTitle => 'As minhas viagens';

  @override
  String get statsTrips => 'Viagens';

  @override
  String get statsDistance => 'Distância total';

  @override
  String get statsHours => 'Tempo a bordo';

  @override
  String get statsStations => 'Estações visitadas';

  @override
  String get statsRoutes => 'Rotas mais frequentes';

  @override
  String get statsMilestones => 'Marcos ferroviários';
}
