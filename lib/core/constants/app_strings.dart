/// Centralized UI copy in Standard Galician (Galego normativo RAG/ILG).
/// Zero-boilerplate localization without code generation.
abstract final class AppStrings {
  // App General
  static const String appName = 'AndénLibre';
  static const String appVersion = '1.1.1 (Build 7)';

  // Bottom Navigation Bar
  static const String navHome = 'Inicio';
  static const String navTickets = 'Billetes';
  static const String navStations = 'Tempo real';
  static const String navMap = 'Mapa';
  static const String navStats = 'Histórico';
  static const String navSettings = 'Axustes';

  // Tab 1: Import / Home
  static const String importTitle = 'Importar billete';
  static const String homeGreeting = 'Ola, onde viaxas hoxe?';
  static const String homeWelcome = 'Benvido a AndénLibre';
  static const String homeUpcomingTrip = 'A túa próxima viaxe';
  static const String homeDepartureIn = 'Saída en';
  static const String homeTripNow = 'A viaxe comeza agora';
  static const String homeTripInProgress = 'En curso';
  static const String homeDeparturePlatform = 'Vía';
  static const String homeAddTicket = 'Engadir billete';
  static const String homeAddTicketHint =
      'Escolle como queres engadir o billete.';
  static const String homeImportPkpass = 'Importar billete (.pkpass)';
  static const String homeImportPdf = 'Importar billete (.pdf)';
  static const String homePkpassDescription = 'Ficheiro de Apple Wallet';
  static const String homePdfDescription =
      'Documento PDF de Renfe, Iryo ou Ouigo';
  static const String homeAddManual = 'Engadir manualmente';
  static const String homeAddManualDescription =
      'Introducir os datos e xerar un código Aztec';
  static const String homeLiveDepartures = 'Saídas en tempo real';
  static const String homeTravelTipsTitle = 'Formatos admitidos';
  static const String homePkpassTip =
      'Importa ficheiros Passbook/Apple Wallet (.pkpass).';
  static const String homePdfTip =
      'Escolle un documento PDF de Renfe, Iryo ou Ouigo.';
  static const String homeShareTip =
      'Tamén podes compartir o ficheiro desde a folla de compartir do dispositivo.';
  static const String homePkpassHelp = 'Como obter un ficheiro .pkpass';
  static const String homePkpassHelpTitle = 'Descargar un billete de Renfe';
  static const String homePkpassHelpStepOne =
      'Na web oficial de Renfe, inicia sesión e accede á sección das túas viaxes.';
  static const String homePkpassHelpStepTwo =
      'Escolle a viaxe e, se está dispoñible, descarga o ficheiro Passbook/Wallet desde o detalle do billete.';
  static const String homePkpassHelpStepThree =
      'En Android, garda o ficheiro .pkpass en Descargas e impórtao desde aquí ou compárteo desde a aplicación Ficheiros.';
  static const String homePkpassHelpFallback =
      'Se non aparece a opción Passbook/Wallet, descarga o PDF e impórtao como PDF.';
  static const String homeStationLoading = 'Consultando circulacións…';
  static const String homeStationLoadError = 'Non se puideron cargar as saídas';
  static const String homeStationNoDepartures =
      'Sen saídas dispoñibles neste momento';
  static String homeStationDepartureCount(int count) => count == 1
      ? '1 circulación dispoñible'
      : '$count circulacións dispoñibles';
  static const String importSubtitle =
      'Importa o teu billete ou engade os datos da viaxe.';
  static const String importActionBtn = 'Seleccionar .pkpass';
  static const String importManualFallback =
      'Ou introduce os datos manualmente';
  static const String importManualBtn = 'Entrada manual de billete';
  static const String importManualTitle = 'Novo billete manual';
  static const String ticketNumber = 'Número de billete';
  static const String importManualOrigin = 'Orixe';
  static const String importManualDestination = 'Destino';
  static const String importManualTrain = 'Número de tren';
  static const String importManualTicketNumber = ticketNumber;
  static const String importManualTrainType = 'Tipo de tren';
  static const String importManualCoach = 'Coche';
  static const String importManualSeat = 'Asento';
  static const String importManualPlatform = 'Vía (opcional)';
  static const String importManualLocalizer = 'Localizador (opcional)';
  static const String datePickerChooseDate = 'Escoller data';
  static const String datePickerChooseTime = 'Escoller hora';
  static const String actionConfirm = 'Confirmar';
  static const String actionClose = 'Pechar';
  static const String importManualPassenger = 'Nome do pasaxeiro';
  static const String importManualSubmit = 'Gardar billete';
  static const String importManualCancel = 'Cancelar';
  static const String importManualOperator = 'Operador';
  static const String importManualRequired = 'Obrigatorio';
  static const String importManualDateRequired = 'Indica a saída e a chegada';
  static const String importRecentTitle = 'Importados recentemente';
  static const String importSuccess = 'O billete importouse correctamente.';
  static const String importSharedError =
      'Non se puido importar o ficheiro compartido. Comproba que siga dispoñible e que sexa un billete válido.';
  static const String importError =
      'Non se puido procesar o ficheiro seleccionado';
  static const String importInvalidFormat = 'Formato de ficheiro non válido';
  static const String importSelectPkpass =
      'Escolle un ficheiro de Apple Wallet coa extensión .pkpass.';
  static const String importSelectPdf =
      'Escolle un documento coa extensión .pdf.';
  static const String pdfMissingStations =
      'Non se puideron identificar a orixe e o destino no PDF.';
  static const String pdfMissingDate =
      'Non se puido identificar a data da viaxe no PDF.';
  static const String pdfMissingTimes =
      'Non se puideron identificar as horas de saída e chegada no PDF.';
  static const String pdfTextUnavailable =
      'Non se puido extraer texto do PDF. Comproba que o documento se le con claridade.';
  static const String walletLinkInvalid =
      'A ligazón de Google Wallet non contén un billete válido.';
  static const String pkpassInvalidArchive =
      'O ficheiro seleccionado non é un arquivo .pkpass ou ZIP válido';
  static const String pkpassMissingPassJson =
      'O ficheiro .pkpass non contén pass.json';
  static const String pkpassMissingTravelDate =
      'O billete non contén a data da viaxe';
  static const String pkpassMissingDepartureTime =
      'O billete non contén a hora de saída';
  static const String pkpassMissingArrivalTime =
      'O billete non contén a hora de chegada';
  static const String pkpassInvalidDepartureTime =
      'O billete contén unha hora de saída non válida';
  static const String pkpassInvalidArrivalTime =
      'O billete contén unha hora de chegada non válida';

  // Tab 2: Tickets Wallet & Pass View
  static const String ticketsTitle = 'As miñas viaxes';
  static const String ticketsEmpty = 'Aínda non tes billetes gardados';
  static const String ticketsEmptySub =
      'Importa un ficheiro .pkpass para comezar a viaxar';
  static const String ticketsUpcoming = 'Viaxes vindeiras';
  static const String ticketsPast = 'Viaxes pasadas';
  static const String ticketsAllDates = 'Todas as datas';
  static const String ticketsThisMonth = 'Este mes';
  static const String ticketsChooseDate = 'Escoller data';
  static const String ticketsNoFilteredTrips =
      'Non hai viaxes para esta selección.';
  static const String ticketOrigin = 'Orixe';
  static const String ticketDestination = 'Destino';
  static const String ticketDeparture = 'Saída';
  static const String ticketArrival = 'Chegada';
  static const String ticketDate = 'Data';
  static const String ticketTrain = 'Tren';
  static const String ticketCar = 'Coche';
  static const String ticketSeat = 'Asento';
  static const String ticketClass = 'Clase';
  static const String ticketPlatform = 'Vía';
  static const String ticketArrivalPlatform = 'Vía de chegada';
  static const String ticketPlatformPending = 'Por asignar';
  static const String ticketPredictedPlatform = 'Vía prevista';
  static const String ticketPredictedShort = 'prev.';
  static const String ticketPredictionHistory =
      'Previsión segundo os días anteriores';
  static const String ticketPassenger = 'Pasaxeiro';
  static const String ticketLocalizer = 'Localizador';
  static const String ticketClose = 'Pechar';
  static const String ticketNoBarcodeBadge = 'Billete sen código dixital';
  static const String ticketNoBarcodeDesc =
      'Amosa o teu documento de identidade e o localizador no control de acceso da estación.';
  static const String ticketManualBarcodeNotice =
      'Billete engadido manualmente sen código de barras orixinal. Engade o PDF, o PKPass ou escanea o código para pasar os tornos.';
  static const String ticketBarcodeMissingNotice =
      'Este billete non ten un código de barras orixinal completo. Engade o ficheiro ou escanea o código para acceder aos tornos.';
  static const String ticketAddBarcode = 'Engadir código QR / Aztec';
  static const String ticketScanBarcode = 'Escanear co dispositivo';
  static const String ticketImportBarcode = 'Importar .pkpass ou imaxe';
  static const String ticketPasteBarcode = 'Introducir código completo';
  static const String ticketBarcodePayloadHint =
      'Pega o contido completo do código de barras';
  static const String ticketBarcodeInvalid =
      'O código é demasiado curto para ser un código de billete válido.';
  static const String ticketBarcodeAttached = 'Código de barras engadido';
  static const String ticketBarcodeScanError =
      'Non se puido ler un código de barras válido.';
  static const String ticketCopyNumber = 'Copiar número';
  static const String ticketCopyLocator = 'Copiar localizador';
  static const String ticketCopied = 'Copiado';
  static const String ticketLiveActivityBtn =
      'Seguir viaxe na pantalla de bloqueo';
  static const String ticketLiveActivityActive =
      'Actividade en directo activada no bloqueo';
  static const String liveActivityPermissionDisabled =
      'Activa as actividades en directo en Axustes de iOS para seguir a viaxe.';
  static const String liveActivitySetupError =
      'Non se puido iniciar a actividade en directo. Comproba que a extensión estea asinada e incluída na aplicación.';
  static const String liveActivityEndError =
      'Non se puido deter a actividade en directo.';
  static const String liveActivityUnavailableValue = 'ND';
  static const String ticketDeleteConfirm = 'Eliminar este billete';
  static const String ticketBrightnessHint =
      'Brillo maximizado para lectura rápida';

  // Tab 3: Station Board (Pantallas ADIF)
  static const String stationsTitle = 'Tempo real';
  static const String stationsDepartures = 'Saídas';
  static const String stationsArrivals = 'Chegadas';
  static const String stationsSearchHint = 'Buscar estación...';
  static const String stationSelectorLabel = 'Estación';
  static const String stationStatusOnTime = 'En hora';
  static const String stationStatusDelayed = 'Con atraso';
  static const String stationStatusBoarding = 'Embarque';
  static const String stationStatusDeparted = 'Saíu';
  static const String stationStatusCancelled = 'Cancelado';
  static const String stationStatusUnknown = 'Estado non dispoñible';
  static const String stationPickerHint = 'Escolle unha estación';
  static const String stationUnknownName = 'Estación non recoñecida';
  static const String stationsNoResults = 'Non se atoparon estacións';
  static const String stationVia = 'Vía';
  static const String stationArrivalVia = 'Vía de chegada';
  static const String stationNearestAction = 'Usar a estación máis próxima';
  static const String stationNearestLoading = 'Buscando estación máis próxima…';
  static const String stationSetAsDefault = 'Usar como predeterminada';
  static const String stationIsDefault = 'Predeterminada';
  static const String stationDefaultUpdated =
      'Estación por defecto actualizada';
  static const String stationLocationServiceDisabled =
      'Activa a localización do dispositivo e téntao de novo.';
  static const String stationLocationPermissionDenied =
      'Permite o acceso á localización para buscar a estación máis próxima.';
  static const String stationLocationPermissionDeniedForever =
      'Activa o permiso de localización nos Axustes do dispositivo.';
  static const String stationNearestUnavailable =
      'Non se puido determinar a estación máis próxima.';
  static const String stationCoordinatesCredit =
      'Coordenadas: © OpenStreetMap contributors (ODbL).';
  static const String stationDestination = 'Destino';
  static const String stationTime = 'Hora';
  static const String stationEstimatedTimeLabel = 'Hora prevista';
  static const String stationTrain = 'Tren';
  static const String stationStops = 'Paradas';
  static const String stationLiveClock = 'Hora local';
  static const String stationNoTrains =
      'Sen circulacións dispoñibles neste momento';
  static const String stationErrorRetry = 'Tentar de novo';
  static const String stationBoardLoadError =
      'Non se puideron cargar as circulacións. Comproba a conexión e téntao de novo.';
  static const String stationNoCommercialBrand = 'RENFE';

  // Tab 4: Live train map
  static const String mapTitle = 'Mapa';
  static const String mapFilterAll = 'Todos';
  static const String mapStationSearchHint = 'Buscar estación';
  static String mapVisibleCount(int visible, int total) =>
      '$visible de $total trens visibles';
  static const String mapFilterHighSpeed = 'AVE / AVANT / AVLO';
  static const String mapFilterIntercityRegional = 'Intercity / Rexional';
  static const String mapFilterCercanias = 'Cercanías';
  static const String mapShortHighSpeed = 'AV';
  static const String mapShortIntercityRegional = 'IC / REG';
  static const String mapShortCercanias = 'CERC';
  static const String mapNorthLocked = 'Norte fixado';
  static const String mapOrientNorth = 'Orientar ao norte';
  static const String mapCenterLocation = 'Centrar na miña localización';
  static const String mapSpainOverview = 'Amosar a vista xeral';
  static const String mapLocationUnavailable =
      'Non se puido obter a localización.';
  static const String mapZoomIn = 'Achegar';
  static const String mapZoomOut = 'Afastar';
  static const String mapUnclassified = 'Sen categoría';
  static const String mapLoading = 'A cargar as posicións…';
  static const String mapUnavailable =
      'Non se puideron cargar as posicións dos trens.';
  static const String mapNoPositions =
      'Non hai posicións dispoñibles neste momento.';
  static const String mapOsmAttribution = '© OpenStreetMap contributors';
  static const String mapRenfePositionsAttribution =
      'Posicións RENFE · CC BY 4.0';
  static const String mapRenfeGtfsAttribution = 'GTFS RENFE · CC BY 4.0';
  static const String mapSpeedUnavailable = 'Velocidade non dispoñible';
  static const String mapSpeedUnit = 'km/h';
  static const String mapDelayMinuteUnit = 'min';
  static const String mapDelayUnavailable = 'Atraso non dispoñible';
  static const String mapNextStop = 'Próxima estación';
  static const String mapOrigin = 'Orixe';
  static const String mapDestination = 'Destino';
  static const String mapPlatform = 'Vía';
  static const String mapUpdatedAt = 'Actualizado';
  static const String mapUnknownService = 'Servizo RENFE';

  // Tab 5: Settings
  static const String settingsTitle = 'Configuración';
  static const String settingsThemeTitle = 'Tema da aplicación';
  static const String settingsThemeDescription =
      'Escolle unha cor de interface. As cores de RENFE e ADIF mantéñense.';
  static const String themeAdif = 'Predeterminado';
  static const String themeOcean = 'Azul atlántico';
  static const String themeAmethyst = 'Amatista';
  static const String themeCoral = 'Coral';
  static const String themeAmber = 'Ámbar';
  static const String themeForest = 'Bosque';
  static const String themeSelected = 'Tema seleccionado';
  static const String settingsLiveActivities = 'Actividades en directo';
  static const String settingsLiveActivitiesDesc =
      'Amosa o progreso e a vía na pantalla de bloqueo e na Illa Dinámica';
  static const String settingsDefaultStation = 'Estación por defecto';
  static const String settingsNearestStationDescription =
      'Usa a localización actual para escoller unha estación do catálogo.';
  static const String settingsSave = 'Gardar axustes';
  static const String settingsSavedSuccess = 'Axustes gardados correctamente';
  static const String settingsConnectionTest = 'Probar conexión';
  static const String settingsConnectionSuccess =
      'Conexión con Supabase correcta';
  static const String settingsConnectionError =
      'Non se puido conectar co servizo';
  static const String settingsAbout = 'Sobre a aplicación';
  static const String settingsVersion = 'Versión';
  static const String settingsRealtimeSources = 'Fontes de datos en tempo real';
  static const String settingsAdifSources =
      'ADIF Infoestacións e Elixe · RENFE: flota e horarios públicos';
  static const String settingsAdifSourcesDescription =
      'A función consulta os feeds públicos de flota e horarios de RENFE. ADIF Infoestacións/Elixe e GTFS-RT aínda non están conectados nesta versión.';
  static const String settingsSupabaseCache = 'Caché de Supabase Edge';
  static const String settingsSupabaseCacheDescription =
      'Actualización cada 30 segundos con validación en directo.';
  static const String settingsWalletPrivacy = 'Apple Wallet (.pkpass)';
  static const String settingsWalletPrivacyDescription =
      'Os billetes gárdanse no dispositivo; só se sincronizan coa túa conta se activas esta opción.';
  static const String settingsTicketReminders = 'Recordatorios dos billetes';
  static const String settingsTicketRemindersDescription =
      'Recibe avisos 24 horas e 2 horas antes da saída. Precisan permiso para notificacións.';
  static const String settingsTicketRemindersPermissionDenied =
      'Non se concedeu permiso para as notificacións. Podes activalo nos axustes do dispositivo.';
  static const String ticketReminderNotificationTitle = 'A túa viaxe achégase';

  static String ticketReminderNotificationBody(
    String origin,
    String destination,
    String departureTime,
  ) =>
      '$origin → $destination: saída ás $departureTime.';

  // Account and ticket synchronization
  static const String accountSyncTitle = 'Conta e sincronización';
  static const String accountSyncSignedOutDescription =
      'Inicia sesión para gardar e sincronizar os teus billetes de xeito privado entre dispositivos.';
  static const String accountSignInOrCreate = 'Iniciar sesión ou crear conta';
  static const String accountSyncSignedInStatus = 'Sincronizado na nube';
  static const String accountSyncInProgress = 'A sincronizar…';
  static const String accountSyncPending = 'Aínda sen sincronizar';
  static const String accountSyncFailedStatus = 'Non se puido sincronizar';
  static const String accountSyncNow = 'Sincronizar agora';
  static const String accountSignOut = 'Pechar sesión';
  static const String accountAuthTitle = 'Conta de AndénLibre';
  static const String legalDisclaimer =
      'AndénLibre é unha aplicación independente sen vinculación nin afiliación oficial con ADIF, RENFE, IRYO nin OUIGO. Os horarios e posicións proceden de fontes abertas públicas.';
  static const String accountEmail = 'Correo electrónico';
  static const String accountPassword = 'Contrasinal';
  static const String accountCode = 'Código de seis cifras';
  static const String accountSignIn = 'Iniciar sesión';
  static const String accountSignUp = 'Crear conta';
  static const String accountHaveAccount = 'Xa tes conta? Inicia sesión';
  static const String accountNeedAccount = 'Non tes conta? Crea unha';
  static const String accountUsePassword = 'Usar correo e contrasinal';
  static const String accountUseCode = 'Usar código enviado por correo';
  static const String accountSendCode = 'Enviar código';
  static const String accountVerifyCode = 'Verificar código';
  static const String accountCodeSent =
      'Enviamos unha ligazón ou un código ao teu correo electrónico.';
  static const String accountCheckEmail =
      'Revisa o correo para confirmar a creación da conta.';
  static const String accountAuthInvalidCredentials =
      'O correo electrónico ou o contrasinal non son correctos.';
  static const String accountEmailNotConfirmed =
      'Confirma o teu enderezo de correo electrónico antes de iniciar sesión.';
  static const String accountEmailAlreadyRegistered =
      'Xa existe unha conta con ese correo electrónico.';
  static const String accountPasswordTooShort =
      'O contrasinal non cumpre os requisitos mínimos.';
  static const String accountInvalidCode =
      'O código non é válido ou caducou. Solicita outro.';
  static const String accountRateLimited =
      'Demasiadas solicitudes. Agarda un pouco e téntao de novo.';
  static const String accountAuthRequestFailed =
      'Non se puido completar a autenticación.';
  static const String accountConnectionFailed =
      'Non hai conexión co servizo. Téntao de novo.';
  static const String accountSyncFailed =
      'Non se puideron sincronizar os billetes. Consérvanse neste dispositivo.';
  static const String accountRequired =
      'Inicia sesión para sincronizar os billetes.';
  static const String accountSignOutFailed =
      'Non se puido pechar a sesión. Téntao de novo.';
  static const String accountSessionVerified =
      'Sesión verificada correctamente';
  static const String accountEmailRequired = 'Escribe un correo válido.';
  static const String accountPasswordRequired = 'Escribe o contrasinal.';
  static const String accountCodeRequired = 'Escribe o código de seis cifras.';
}
