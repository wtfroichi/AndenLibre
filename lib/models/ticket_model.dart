import '../core/theme/operator_themes.dart';

enum BarcodeType {
  aztec,
  qrCode,
  pdf417,
  code128,
  unknown,
}

class TicketBarcode {
  final String message;
  final BarcodeType format;
  final String? altText;
  final String? messageEncoding;
  final String? rawFormat;

  const TicketBarcode({
    required this.message,
    this.format = BarcodeType.aztec,
    this.altText,
    this.messageEncoding,
    this.rawFormat,
  });

  bool get hasFullPayload => message.trim().length >= 32;

  factory TicketBarcode.fromJson(Map<String, dynamic> json) {
    final formatStr = json['format']?.toString() ?? '';
    BarcodeType format = BarcodeType.unknown;
    if (formatStr.contains('PKBarcodeFormatAztec') || formatStr == 'aztec') {
      format = BarcodeType.aztec;
    } else if (formatStr.contains('PKBarcodeFormatQR') || formatStr == 'qr') {
      format = BarcodeType.qrCode;
    } else if (formatStr.contains('PKBarcodeFormatPDF417') ||
        formatStr == 'pdf417') {
      format = BarcodeType.pdf417;
    } else if (formatStr.contains('PKBarcodeFormatCode128') ||
        formatStr == 'code128') {
      format = BarcodeType.code128;
    }

    return TicketBarcode(
      message: json['message']?.toString() ?? '',
      format: format,
      altText: json['altText']?.toString(),
      messageEncoding: json['messageEncoding']?.toString(),
      rawFormat: json['format']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'message': message,
        'format': format.name,
        if (altText != null) 'altText': altText,
        if (messageEncoding != null) 'messageEncoding': messageEncoding,
        if (rawFormat != null) 'rawFormat': rawFormat,
      };
}

class TicketModel {
  final String id;
  final RailOperator operator;
  final String origin;
  final String originCode;
  final String destination;
  final String destinationCode;
  final DateTime departureTime;
  final DateTime arrivalTime;
  final String trainNumber;
  final String trainType; // AVE, AVANT, AVLO, INTERCITY, REGIONAL, CERCANÍAS
  final String? trainSeries;
  final String coach;
  final String seat;
  final String seatClass;
  final String? platform;
  final String? arrivalPlatform;
  final String? predictedPlatform;
  final double? predictionConfidence;
  final String passengerName;
  final String? ticketNumber;
  final String bookingReference; // Localizador
  final TicketBarcode? barcode;
  final bool isManualEntry;
  final String? originalPkpassBase64;

  const TicketModel({
    required this.id,
    required this.operator,
    required this.origin,
    required this.originCode,
    required this.destination,
    required this.destinationCode,
    required this.departureTime,
    required this.arrivalTime,
    required this.trainNumber,
    required this.trainType,
    this.trainSeries,
    required this.coach,
    required this.seat,
    required this.seatClass,
    this.platform,
    this.arrivalPlatform,
    this.predictedPlatform,
    this.predictionConfidence,
    required this.passengerName,
    this.ticketNumber,
    required this.bookingReference,
    this.barcode,
    this.isManualEntry = false,
    this.originalPkpassBase64,
  });

  Duration get travelDuration => arrivalTime.difference(departureTime);

  TicketModel copyWith({
    TicketBarcode? barcode,
    String? trainSeries,
  }) =>
      TicketModel(
        id: id,
        operator: operator,
        origin: origin,
        originCode: originCode,
        destination: destination,
        destinationCode: destinationCode,
        departureTime: departureTime,
        arrivalTime: arrivalTime,
        trainNumber: trainNumber,
        trainType: trainType,
        trainSeries: trainSeries ?? this.trainSeries,
        coach: coach,
        seat: seat,
        seatClass: seatClass,
        platform: platform,
        arrivalPlatform: arrivalPlatform,
        predictedPlatform: predictedPlatform,
        predictionConfidence: predictionConfidence,
        passengerName: passengerName,
        ticketNumber: ticketNumber,
        bookingReference: bookingReference,
        barcode: barcode ?? this.barcode,
        isManualEntry: isManualEntry,
        originalPkpassBase64: originalPkpassBase64,
      );

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    final ticketNumber = json['ticketNumber'] as String?;
    final rawBarcode = json['barcode'] != null
        ? TicketBarcode.fromJson(json['barcode'] as Map<String, dynamic>)
        : null;
    final isLegacySyntheticBarcode = rawBarcode != null &&
        rawBarcode.message.trim().length < 32 &&
        rawBarcode.message.trim() == ticketNumber?.trim();
    return TicketModel(
      id: json['id'] as String,
      operator: RailOperator.values.byName(json['operator'] as String),
      origin: json['origin'] as String,
      originCode: json['originCode'] as String,
      destination: json['destination'] as String,
      destinationCode: json['destinationCode'] as String,
      departureTime: DateTime.parse(json['departureTime'] as String),
      arrivalTime: DateTime.parse(json['arrivalTime'] as String),
      trainNumber: json['trainNumber'] as String,
      trainType: json['trainType'] as String,
      trainSeries: json['trainSeries'] as String?,
      coach: json['coach'] as String,
      seat: json['seat'] as String,
      seatClass: json['seatClass'] as String,
      platform: json['platform'] as String?,
      arrivalPlatform: json['arrivalPlatform'] as String?,
      predictedPlatform: json['predictedPlatform'] as String?,
      predictionConfidence: (json['predictionConfidence'] as num?)?.toDouble(),
      passengerName: json['passengerName'] as String,
      ticketNumber: ticketNumber,
      bookingReference: json['bookingReference'] as String,
      barcode: rawBarcode?.hasFullPayload == true ? rawBarcode : null,
      isManualEntry: json['isManualEntry'] as bool? ?? isLegacySyntheticBarcode,
      originalPkpassBase64: json['originalPkpassBase64'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'operator': operator.name,
        'origin': origin,
        'originCode': originCode,
        'destination': destination,
        'destinationCode': destinationCode,
        'departureTime': departureTime.toIso8601String(),
        'arrivalTime': arrivalTime.toIso8601String(),
        'trainNumber': trainNumber,
        'trainType': trainType,
        if (trainSeries != null) 'trainSeries': trainSeries,
        'coach': coach,
        'seat': seat,
        'seatClass': seatClass,
        if (platform != null) 'platform': platform,
        if (arrivalPlatform != null) 'arrivalPlatform': arrivalPlatform,
        if (predictedPlatform != null) 'predictedPlatform': predictedPlatform,
        if (predictionConfidence != null)
          'predictionConfidence': predictionConfidence,
        'passengerName': passengerName,
        if (ticketNumber != null) 'ticketNumber': ticketNumber,
        'bookingReference': bookingReference,
        if (isManualEntry) 'isManualEntry': true,
        if (originalPkpassBase64 != null)
          'originalPkpassBase64': originalPkpassBase64,
        if (barcode != null) 'barcode': barcode!.toJson(),
      };
}
