import 'dart:convert';

import 'package:barcode_widget/barcode_widget.dart' hide BarcodeType;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart'
    show BarcodeCapture, BarcodeFormat, MobileScanner, MobileScannerController;
import 'package:app_settings/app_settings.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/adif_stations.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/operator_themes.dart';
import '../../core/widgets/glass_container.dart';
import '../../models/ticket_model.dart';
import '../../services/live_activity_service.dart';
import '../../services/local_file_system.dart';
import '../../services/pkpass_parser_service.dart';
import '../../services/track_prediction_service.dart';
import '../../services/apple_wallet_service.dart';
import '../../l10n/app_localizations.dart';

enum _BarcodeAction { scan, import, paste }

class TicketDetailSheet extends StatefulWidget {
  final TicketModel ticket;
  final VoidCallback onDelete;
  final Future<void> Function(TicketModel) onUpdate;

  const TicketDetailSheet({
    super.key,
    required this.ticket,
    required this.onDelete,
    required this.onUpdate,
  });

  @override
  State<TicketDetailSheet> createState() => _TicketDetailSheetState();
}

class _TicketDetailSheetState extends State<TicketDetailSheet> {
  bool _isActivityRunning = false;
  bool _isActivityLoading = false;
  bool _barcodeBrightnessEnabled = false;

  @override
  void dispose() {
    if (_barcodeBrightnessEnabled) {
      ScreenBrightness().resetApplicationScreenBrightness();
    }
    super.dispose();
  }

  Future<void> _toggleBarcodeBrightness() async {
    try {
      if (_barcodeBrightnessEnabled) {
        await ScreenBrightness().resetApplicationScreenBrightness();
      } else {
        await ScreenBrightness().setApplicationScreenBrightness(1.0);
      }
      if (!mounted) return;
      setState(() => _barcodeBrightnessEnabled = !_barcodeBrightnessEnabled);
    } catch (_) {}
  }

  bool _supportsPlayRenfe(TicketModel ticket) {
    final service = '${ticket.trainType} ${ticket.trainNumber}'.toUpperCase();
    return service.contains('AVE') ||
        service.contains('AVLO') ||
        service.contains('ALVIA');
  }

  Future<void> _copyText(String value) async {
    if (value.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value.trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.ticketCopied)),
    );
  }

  Future<void> _attachBarcode(TicketBarcode barcode) async {
    if (!barcode.hasFullPayload || barcode.format == BarcodeType.unknown) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.ticketBarcodeInvalid)),
        );
      }
      return;
    }
    await widget.onUpdate(widget.ticket.copyWith(barcode: barcode));
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.ticketBarcodeAttached)),
    );
  }

  Future<void> _showBarcodeActions() async {
    final action = await showModalBottomSheet<_BarcodeAction>(
      context: context,
      backgroundColor: AppTheme.getBackgroundColor(context),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: const Text(AppStrings.ticketScanBarcode),
              onTap: () => Navigator.pop(sheetContext, _BarcodeAction.scan),
            ),
            ListTile(
              leading: const Icon(Icons.file_open_outlined),
              title: const Text(AppStrings.ticketImportBarcode),
              onTap: () => Navigator.pop(sheetContext, _BarcodeAction.import),
            ),
            ListTile(
              leading: const Icon(Icons.content_paste_go),
              title: const Text(AppStrings.ticketPasteBarcode),
              onTap: () => Navigator.pop(sheetContext, _BarcodeAction.paste),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _BarcodeAction.scan:
        final barcode = await _scanBarcode();
        if (barcode != null) await _attachBarcode(barcode);
      case _BarcodeAction.import:
        await _importBarcodeFile();
      case _BarcodeAction.paste:
        await _pasteBarcode();
    }
  }

  Future<TicketBarcode?> _scanBarcode() async {
    var didScan = false;
    return showModalBottomSheet<TicketBarcode>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(sheetContext).size.height * 0.82,
        child: Stack(
          children: [
            MobileScanner(
              onDetect: (capture) {
                if (didScan) return;
                for (final scanned in capture.barcodes) {
                  final value = scanned.rawValue?.trim();
                  if (value == null || value.length < 32) continue;
                  final format = switch (scanned.format) {
                    BarcodeFormat.aztec => BarcodeType.aztec,
                    BarcodeFormat.qrCode => BarcodeType.qrCode,
                    BarcodeFormat.pdf417 => BarcodeType.pdf417,
                    BarcodeFormat.code128 => BarcodeType.code128,
                    _ => BarcodeType.unknown,
                  };
                  if (format != BarcodeType.unknown) {
                    didScan = true;
                    Navigator.of(sheetContext).pop(TicketBarcode(
                      message: value,
                      format: format,
                      rawFormat: scanned.format.name,
                    ));
                    return;
                  }
                }
              },
            ),
            Positioned(
              top: 12,
              right: 12,
              child: IconButton.filledTonal(
                onPressed: () => Navigator.of(sheetContext).pop(),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _importBarcodeFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pkpass', 'png', 'jpg', 'jpeg'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.name.toLowerCase().endsWith('.pkpass')) {
        var bytes = file.bytes;
        if (bytes == null && file.path != null && !kIsWeb) {
          bytes = await readLocalFileBytes(file.path!);
        }
        if (bytes != null) {
          final parsed = PkpassParserService.parse(
            bytes,
          );
          final barcode = parsed.barcode;
          if (barcode != null) await _attachBarcode(barcode);
          return;
        }
      } else if (!kIsWeb && file.path != null) {
        final scannerController = MobileScannerController();
        late final BarcodeCapture? capture;
        try {
          capture = await scannerController.analyzeImage(file.path!);
        } finally {
          await scannerController.dispose();
        }
        final scannedBarcodes = capture?.barcodes
            .where((item) => (item.rawValue?.trim().length ?? 0) >= 32)
            .toList();
        final scanned = scannedBarcodes == null || scannedBarcodes.isEmpty
            ? null
            : scannedBarcodes.first;
        final value = scanned?.rawValue?.trim();
        if (scanned != null && value != null) {
          final format = switch (scanned.format) {
            BarcodeFormat.aztec => BarcodeType.aztec,
            BarcodeFormat.qrCode => BarcodeType.qrCode,
            BarcodeFormat.pdf417 => BarcodeType.pdf417,
            BarcodeFormat.code128 => BarcodeType.code128,
            _ => BarcodeType.unknown,
          };
          await _attachBarcode(TicketBarcode(
            message: value,
            format: format,
            rawFormat: scanned.format.name,
          ));
          return;
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.ticketBarcodeScanError)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.ticketBarcodeScanError)),
        );
      }
    }
  }

  Future<void> _pasteBarcode() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.ticketPasteBarcode),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: AppStrings.ticketBarcodePayloadHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(AppStrings.importManualCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text(AppStrings.actionConfirm),
          ),
        ],
      ),
    );
    controller.dispose();
    final payload = value?.trim();
    if (payload == null || payload.isEmpty || !mounted) return;
    await _attachBarcode(TicketBarcode(
      message: payload,
      format: BarcodeType.aztec,
      rawFormat: 'PKBarcodeFormatAztec',
    ));
  }

  Widget _buildReferenceValue(String label, String? value, String tooltip) {
    if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.isDark(context)
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  value.trim(),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontFamily: 'monospace',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: tooltip,
            onPressed: () => _copyText(value),
            icon: const Icon(Icons.content_copy_rounded, size: 18),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _isActivityRunning =
        LiveActivityService.instance.activeTicketId == widget.ticket.id;
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  String _stationCodeForDisplay(String code) {
    final trimmed = code.trim();
    return RegExp(r'^\d+$').hasMatch(trimmed)
        ? AdifStations.resolveName(trimmed)
        : trimmed;
  }

  Future<void> _toggleLiveActivity() async {
    if (_isActivityLoading) return;
    setState(() => _isActivityLoading = true);
    try {
      if (_isActivityRunning) {
        await LiveActivityService.instance
            .suppressAutomaticActivity(widget.ticket.id);
        await LiveActivityService.instance.endActivity();
        if (!mounted) return;
        setState(() => _isActivityRunning = false);
      } else {
        await LiveActivityService.instance
            .allowAutomaticActivity(widget.ticket.id);
        final id = await LiveActivityService.instance
            .startOrUpdateActivity(widget.ticket);
        if (!mounted) return;
        setState(() => _isActivityRunning = id != null);
      }
    } on LiveActivityException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${AppStrings.liveActivitySetupError} (${error.toString()})',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActivityLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = OperatorThemes.forTrain(
      widget.ticket.operator,
      widget.ticket.trainType,
      isDark: AppTheme.isDark(context),
    );
    final ticketNumber = widget.ticket.ticketNumber?.trim();
    final barcode = widget.ticket.barcode;
    final barcodeData = barcode?.message.trim() ?? '';
    final hasScannableBarcode = barcode != null &&
        barcode.format != BarcodeType.unknown &&
        barcode.hasFullPayload;
    final originCode = _stationCodeForDisplay(widget.ticket.originCode);
    final destinationCode =
        _stationCodeForDisplay(widget.ticket.destinationCode);
    final origin = AdifStations.resolveName(widget.ticket.origin);
    final destination = AdifStations.resolveName(widget.ticket.destination);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final onSurface = theme.colorScheme.onSurface;
    final onSurfaceVariant = theme.colorScheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getBackgroundColor(context),
        borderRadius: BorderRadius.zero,
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: onSurfaceVariant.withValues(alpha: 0.38),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  shape: const StadiumBorder(),
                  backgroundColor: AppTheme.adifPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(44, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text(AppStrings.ticketClose),
              ),
            ),
            const SizedBox(height: 8),

            // Main Dynamic Pass Header
            GlassContainer(
              padding: const EdgeInsets.all(20),
              borderRadius: 24,
              backgroundColor: isDark
                  ? style.primary.withValues(alpha: 0.2)
                  : style.primary.withValues(alpha: 0.08),
              borderColor: AppTheme.getGlassBorder(context),
              glowColor: style.primary,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: style.badgeBackground,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          style.name.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: style.badgeText,
                          ),
                        ),
                      ),
                      if (widget.ticket.bookingReference.trim().isNotEmpty)
                        Text(
                          '${AppStrings.ticketLocalizer}: ${widget.ticket.bookingReference}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Route and times share one aligned two-row layout.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(originCode,
                                style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: onSurface)),
                            if (origin != originCode)
                              _StationMarquee(
                                  text: origin, color: onSurfaceVariant),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.train_rounded,
                            color: style.primary, size: 28),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(destinationCode,
                                style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: onSurface)),
                            if (destination != destinationCode)
                              _StationMarquee(
                                  text: destination,
                                  color: onSurfaceVariant,
                                  alignment: Alignment.centerRight),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _formatTime(widget.ticket.departureTime),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: onSurface,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 44),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            _formatTime(widget.ticket.arrivalTime),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<TicketTrackInfo>(
                    future: TrackPredictionService.instance
                        .forTicket(widget.ticket),
                    builder: (context, snapshot) {
                      final info = snapshot.data;
                      final departure = info?.departurePlatform ??
                          info?.predictedPlatform ??
                          widget.ticket.platform ??
                          widget.ticket.predictedPlatform ??
                          AppStrings.ticketPlatformPending;
                      final arrival = info?.arrivalPlatform ??
                          widget.ticket.arrivalPlatform ??
                          AppStrings.ticketPlatformPending;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildInfoItem(
                              AppStrings.ticketPlatform,
                              departure,
                              onSurface,
                              onSurfaceVariant,
                              highlight:
                                  departure != AppStrings.ticketPlatformPending,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildInfoItem(
                              AppStrings.ticketArrivalPlatform,
                              arrival,
                              onSurface,
                              onSurfaceVariant,
                              highlight:
                                  arrival != AppStrings.ticketPlatformPending,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildSeriesSelector(
                                onSurface, onSurfaceVariant),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (hasScannableBarcode) ...[
              // High-Contrast Bright Aztec/QR Card
              Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleBarcodeBrightness,
                      child: SizedBox(
                        width: 220,
                        height:
                            barcode.format == BarcodeType.pdf417 ? 140 : 180,
                        child: _buildBarcode(
                          barcode,
                          barcodeData,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      ticketNumber != null && ticketNumber.isNotEmpty
                          ? '${AppStrings.ticketNumber}: $ticketNumber'
                          : widget.ticket.barcode?.altText ??
                              widget.ticket.bookingReference,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _barcodeBrightnessEnabled
                          ? 'Brillo máximo activado · Toca de novo para restaurar'
                          : AppStrings.ticketBrightnessHint,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Reference card for tickets without a verified full payload.
              GlassContainer(
                padding: const EdgeInsets.all(22),
                borderRadius: 24,
                borderColor:
                    style.primary.withValues(alpha: isDark ? 0.4 : 0.25),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: style.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: style.primary.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        Icons.confirmation_number_outlined,
                        size: 30,
                        color: style.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      AppStrings.ticketNoBarcodeBadge,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const SizedBox(height: 12),
                    _buildReferenceValue(
                      AppStrings.ticketNumber,
                      ticketNumber,
                      AppStrings.ticketCopyNumber,
                    ),
                    const SizedBox(height: 8),
                    _buildReferenceValue(
                      AppStrings.ticketLocalizer,
                      widget.ticket.bookingReference,
                      AppStrings.ticketCopyLocator,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.ticket.isManualEntry
                          ? AppStrings.ticketManualBarcodeNotice
                          : AppStrings.ticketBarcodeMissingNotice,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showBarcodeActions,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text(AppStrings.ticketAddBarcode),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Seat & Passenger Info
            GlassContainer(
              padding: const EdgeInsets.all(18),
              borderRadius: 24,
              child: Column(
                children: [
                  _buildInfoRow(AppStrings.ticketPassenger,
                      widget.ticket.passengerName, onSurface, onSurfaceVariant),
                  Divider(
                      color: isDark ? Colors.white12 : Colors.black12,
                      height: 20),
                  _buildInfoRow(
                      AppStrings.ticketDate,
                      _formatDate(widget.ticket.departureTime),
                      onSurface,
                      onSurfaceVariant),
                  Divider(
                      color: isDark ? Colors.white12 : Colors.black12,
                      height: 20),
                  Row(
                    children: [
                      Expanded(
                          child: _buildInfoItem(
                              AppStrings.ticketTrain,
                              widget.ticket.trainNumber,
                              onSurface,
                              onSurfaceVariant)),
                      Expanded(
                          child: _buildInfoItem(
                              AppStrings.ticketCar,
                              widget.ticket.coach,
                              onSurface,
                              onSurfaceVariant)),
                      Expanded(
                          child: _buildInfoItem(AppStrings.ticketSeat,
                              widget.ticket.seat, onSurface, onSurfaceVariant)),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (widget.ticket.originalPkpassBase64 != null &&
                !kIsWeb &&
                defaultTargetPlatform == TargetPlatform.iOS)
              OutlinedButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await AppleWalletService.presentPass(Uint8List.fromList(
                        base64Decode(widget.ticket.originalPkpassBase64!)));
                  } catch (error) {
                    if (mounted) {
                      messenger.showSnackBar(
                          SnackBar(content: Text(error.toString())));
                    }
                  }
                },
                icon: const Icon(Icons.wallet),
                label: Text(AppLocalizations.of(context)!.walletAdd),
              ),
            if (widget.ticket.originalPkpassBase64 == null &&
                !kIsWeb &&
                defaultTargetPlatform == TargetPlatform.iOS)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(AppLocalizations.of(context)!.walletUnavailable,
                    textAlign: TextAlign.center),
              ),
            if (_supportsPlayRenfe(widget.ticket) && !kIsWeb)
              Column(children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final portal = Uri.parse('http://playrenfe.renfe.com');
                    if (!await launchUrl(portal,
                        mode: LaunchMode.externalApplication)) {
                      await AppSettings.openAppSettings(
                          type: AppSettingsType.wifi);
                    }
                  },
                  icon: const Icon(Icons.wifi),
                  label: Text(AppLocalizations.of(context)!.wifiConnect),
                ),
                Text(AppLocalizations.of(context)!.wifiHelper,
                    textAlign: TextAlign.center),
              ]),

            if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) ...[
              // Live Activity controls exist on iOS and Android only.
              GlassContainer(
                padding: const EdgeInsets.symmetric(vertical: 14),
                borderRadius: 24,
                glowColor: _isActivityRunning
                    ? AppTheme.adifTeal
                    : AppTheme.renfePrimary,
                onTap: _isActivityLoading ? null : _toggleLiveActivity,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isActivityLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppTheme.renfePrimary),
                      )
                    else
                      Icon(
                        _isActivityRunning
                            ? Icons.lock_clock
                            : Icons.bolt_rounded,
                        color: _isActivityRunning
                            ? AppTheme.adifTeal
                            : AppTheme.renfePrimary,
                        size: 22,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      _isActivityRunning
                          ? AppStrings.ticketLiveActivityActive
                          : AppStrings.ticketLiveActivityBtn,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Delete action
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                widget.onDelete();
              },
              child: const Text(
                AppStrings.ticketDeleteConfirm,
                style: TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
      String label, String value, Color onSurface, Color onSurfaceVariant) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: onSurfaceVariant, fontSize: 13)),
        Text(
          value,
          style: TextStyle(
            color: onSurface,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildSeriesSelector(Color onSurface, Color onSurfaceVariant) {
    const series = <String>[
      'S-106 (Avril)',
      'S-112',
      'S-102',
      'S-103',
      'S-130',
      'S-730',
      'S-121',
      'S-114',
      'S-104',
      'S-449',
      'S-599',
      'S-447',
      'Civia',
      'Outra / Sen especificar',
    ];
    final value = widget.ticket.trainSeries ?? '—';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SERIE',
          style: TextStyle(
            color: onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        PopupMenuButton<String>(
          onSelected: (selected) async {
            await widget.onUpdate(
              widget.ticket.copyWith(trainSeries: selected),
            );
          },
          color: AppTheme.getSurfaceColor(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          itemBuilder: (_) => [
            for (final item in series)
              PopupMenuItem<String>(
                value: item,
                child: Text(item),
              ),
          ],
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppTheme.adifTeal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: AppTheme.adifTeal.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.expand_more_rounded,
                  size: 16,
                  color: onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem(
      String label, String value, Color onSurface, Color onSurfaceVariant,
      {bool highlight = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
              color: onSurfaceVariant, fontSize: 10, letterSpacing: 0.5),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: highlight ? AppTheme.adifTeal : onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildBarcode(TicketBarcode barcode, String data) {
    final Barcode barcodeType;
    switch (barcode.format) {
      case BarcodeType.aztec:
        barcodeType = Barcode.aztec();
        break;
      case BarcodeType.pdf417:
        barcodeType = Barcode.pdf417();
        break;
      case BarcodeType.qrCode:
        barcodeType = Barcode.qrCode();
        break;
      case BarcodeType.code128:
        barcodeType = Barcode.code128();
        break;
      case BarcodeType.unknown:
        barcodeType = Barcode.qrCode();
        break;
    }

    return BarcodeWidget(
      barcode: barcodeType,
      data: data,
      color: Colors.black,
      backgroundColor: Colors.white,
      drawText: false,
      padding: const EdgeInsets.all(8),
      errorBuilder: (context, error) => Text(
        AppStrings.ticketNoBarcodeBadge,
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.red.shade700),
      ),
    );
  }
}

class _StationMarquee extends StatefulWidget {
  final String text;
  final Color color;
  final Alignment alignment;
  const _StationMarquee(
      {required this.text,
      required this.color,
      this.alignment = Alignment.centerLeft});

  @override
  State<_StationMarquee> createState() => _StationMarqueeState();
}

class _StationMarqueeState extends State<_StationMarquee> {
  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_controller.hasClients) return;
      while (mounted &&
          _controller.hasClients &&
          _controller.position.maxScrollExtent > 0) {
        await Future<void>.delayed(const Duration(seconds: 2));
        if (!mounted || !_controller.hasClients) return;
        await _controller.animateTo(_controller.position.maxScrollExtent,
            duration: const Duration(seconds: 4), curve: Curves.linear);
        await Future<void>.delayed(const Duration(seconds: 2));
        if (!mounted || !_controller.hasClients) return;
        await _controller.animateTo(0,
            duration: const Duration(seconds: 4), curve: Curves.linear);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        child: Align(
            alignment: widget.alignment,
            child: Text(widget.text,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(fontSize: 14, color: widget.color))),
      );
}
