import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/constants/app_strings.dart';
import 'pdf_ticket_parser_service.dart';
import 'pkpass_parser_service.dart';
import 'local_file_system.dart';
import 'ticket_repository.dart';
import 'google_wallet_jwt_parser.dart';

class SharingService with WidgetsBindingObserver {
  static const MethodChannel _channel =
      MethodChannel('com.rprieto.andenlibre/sharing');

  final TicketRepository ticketRepository;
  final void Function() onTicketImported;
  final ValueChanged<String> onOpenTicket;
  final ValueChanged<String> onImportError;
  bool _isReadingInbox = false;
  final Set<String> _processingPaths = <String>{};
  final Set<String> _processedPaths = <String>{};

  SharingService({
    required this.ticketRepository,
    required this.onTicketImported,
    required this.onOpenTicket,
    required this.onImportError,
  });

  void init() {
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.macOS) return;
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onPassReceived':
          final path = call.arguments as String?;
          if (path != null && path.isNotEmpty) {
            await _processFile(path);
          }
          return;
        case 'onImportInbox':
          await _processSharedInbox();
          return;
        case 'onWalletUrlReceived':
          final url = call.arguments as String?;
          if (url != null && url.isNotEmpty) {
            await _processWalletUrl(url);
          }
          return;
        case 'onOpenTicket':
          final ticketId = call.arguments as String?;
          if (ticketId != null && ticketId.isNotEmpty) onOpenTicket(ticketId);
          return;
      }
    });
    unawaited(_checkInitialPass());
    unawaited(_openInitialTicket());
    unawaited(_processSharedInbox());
  }

  Future<void> _openInitialTicket() async {
    try {
      final ticketId =
          await _channel.invokeMethod<String>('getInitialTicketId');
      if (ticketId != null && ticketId.isNotEmpty) onOpenTicket(ticketId);
    } on MissingPluginException {
      return;
    } on PlatformException catch (error) {
      _reportError(error.message ?? error.code);
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_processSharedInbox());
    }
  }

  Future<void> _checkInitialPass() async {
    try {
      final initialPath = await _channel.invokeMethod<String>('getInitialPass');
      if (initialPath != null && initialPath.isNotEmpty) {
        await _processFile(initialPath);
      }
    } on MissingPluginException {
      onImportError('A importación compartida só está dispoñible en iOS.');
    } on PlatformException catch (error) {
      _reportError(error.message ?? error.code);
    }
  }

  Future<void> _processSharedInbox() async {
    if (_isReadingInbox) return;
    _isReadingInbox = true;
    try {
      final paths =
          await _channel.invokeListMethod<String>('getSharedInbox') ?? [];
      for (final path in paths) {
        await _processFile(path, sharedInbox: true);
      }
    } on MissingPluginException {
      return;
    } on PlatformException catch (error) {
      _reportError(error.message ?? error.code);
    } finally {
      _isReadingInbox = false;
    }
  }

  Future<void> _processWalletUrl(String url) async {
    try {
      final tickets = GoogleWalletJwtParser.parseSaveLink(url);
      for (final ticket in tickets) {
        await ticketRepository.saveTicket(ticket);
      }
      if (tickets.isNotEmpty) onTicketImported();
    } catch (error) {
      _reportError(error.toString());
    }
  }

  Future<void> _processFile(String path, {bool sharedInbox = false}) async {
    if (_processingPaths.contains(path) || _processedPaths.contains(path)) {
      return;
    }
    _processingPaths.add(path);
    try {
      if (!await localFileExists(path)) {
        throw const FormatException('O ficheiro compartido xa non existe.');
      }
      final bytes = await readLocalFileBytes(path);
      if (bytes == null) throw const FormatException(AppStrings.importError);
      final ticket = path.toLowerCase().endsWith('.pdf')
          ? await PdfTicketParserService.parse(bytes)
          : PkpassParserService.parse(bytes);
      await ticketRepository.saveTicket(ticket);
      _processedPaths.add(path);
      onTicketImported();
      try {
        if (sharedInbox) {
          await _channel.invokeMethod<void>('removeSharedInboxItem', path);
        } else {
          await deleteLocalFile(path);
        }
      } catch (_) {
        // The ticket is already saved; a cleanup failure must not undo import.
      }
    } on PlatformException catch (error) {
      _reportError(error.message ?? error.code);
    } catch (error) {
      _reportError(error.toString());
    } finally {
      _processingPaths.remove(path);
    }
  }

  void _reportError(String detail) {
    onImportError('Non se puido importar o ficheiro compartido: $detail');
  }
}
