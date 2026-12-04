import 'dart:async';
import 'dart:convert';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_strings.dart';
import '../models/ticket_model.dart';
import 'settings_service.dart';
import 'ticket_repository.dart';

class AuthSyncException implements Exception {
  final String message;

  const AuthSyncException(this.message);

  @override
  String toString() => message;
}

class AuthSyncService extends ChangeNotifier with WidgetsBindingObserver {
  static const _outboxKey = 'adif_connect_ticket_sync_outbox_v1';
  static const _ticketOwnersKey = 'andenlibre_ticket_sync_owners_v1';
  static const _deletedTicketIdsKey = 'adif_connect_deleted_ticket_ids_v1';
  static const _pendingLanguageKey = 'settings_pending_language_sync';

  final SupabaseClient _client;
  final LocalTicketRepository _localRepository;
  final SettingsService _settingsService;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<Uri>? _appLinkSubscription;
  Future<void>? _syncTask;
  Future<void> _outboxWrite = Future<void>.value();
  List<Map<String, dynamic>> _outbox = [];
  final Map<String, String> _ticketOwners = {};
  final Set<String> _deletedTicketIds = {};
  bool _initialized = false;
  bool _canMergeUnownedLocalTickets = true;
  bool _isSyncing = false;
  bool _hasSynced = false;
  String? _syncError;
  bool _authLinkVerified = false;

  AuthSyncService({
    required LocalTicketRepository localRepository,
    required SettingsService settingsService,
    SupabaseClient? client,
  })  : _localRepository = localRepository,
        _settingsService = settingsService,
        _client = client ?? Supabase.instance.client;

  String? get userEmail => _client.auth.currentUser?.email;
  bool get isSignedIn => _client.auth.currentUser != null;
  bool get isSyncing => _isSyncing;
  bool get hasSynced => _hasSynced;
  String? get syncError => _syncError;
  bool get authLinkVerified => _authLinkVerified;

  bool consumeAuthLinkConfirmation() {
    final confirmed = _authLinkVerified;
    _authLinkVerified = false;
    return confirmed;
  }

  String? get _emailRedirectTo =>
      kIsWeb ? null : 'andenlibre://login-callback/';

  Future<void> initialize() async {
    if (_initialized) return;
    WidgetsBinding.instance.addObserver(this);
    if (!kIsWeb) {
      final appLinks = AppLinks();
      try {
        final initialLink = await appLinks.getInitialLink();
        if (initialLink != null) await handleAuthDeepLink(initialLink);
      } catch (_) {}
      _appLinkSubscription = appLinks.uriLinkStream.listen(
        (uri) => unawaited(handleAuthDeepLink(uri)),
      );
    }
    try {
      final preferences = await SharedPreferences.getInstance();
      final storedOutbox = preferences.getString(_outboxKey);
      if (storedOutbox != null) {
        final decoded = jsonDecode(storedOutbox) as List<dynamic>;
        _outbox = decoded
            .whereType<Map<String, dynamic>>()
            .map((entry) => Map<String, dynamic>.from(entry))
            .toList();
      }
      _deletedTicketIds.addAll(
        preferences.getStringList(_deletedTicketIdsKey) ?? const [],
      );
    } catch (_) {
      _outbox = [];
    }
    try {
      final preferences = await SharedPreferences.getInstance();
      final storedOwners = preferences.getString(_ticketOwnersKey);
      if (storedOwners != null) {
        final decodedOwners = jsonDecode(storedOwners);
        if (decodedOwners is Map<String, dynamic>) {
          for (final entry in decodedOwners.entries) {
            if (entry.value is String) {
              _ticketOwners[entry.key] = entry.value as String;
            }
          }
        }
      }
    } catch (_) {
      _canMergeUnownedLocalTickets = false;
    }
    try {
      _authSubscription = _client.auth.onAuthStateChange.listen(
        (state) {
          notifyListeners();
          if (state.session != null &&
              (state.event == AuthChangeEvent.signedIn ||
                  state.event == AuthChangeEvent.initialSession)) {
            unawaited(_syncAfterAuthentication());
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          _syncError = _authErrorMessage(error);
          notifyListeners();
        },
      );
    } catch (error) {
      // Keep local tickets usable if the auth event stream cannot initialize.
      _syncError = _authErrorMessage(error);
    }
    _initialized = true;
    if (isSignedIn) unawaited(_syncAfterAuthentication());
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && isSignedIn) {
      unawaited(_syncAfterAuthentication());
    }
  }

  Future<void> syncPreferredLanguage(String language) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_pendingLanguageKey, language);
    final userId = _client.auth.currentUser?.id;
    if (userId != null) await _flushPreferredLanguage(userId);
  }

  Future<void> signInWithPassword(String email, String password) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } catch (error) {
      throw AuthSyncException(_authErrorMessage(error));
    }
  }

  Future<void> handleAuthDeepLink(Uri uri) async {
    if (uri.scheme != 'andenlibre' || uri.host != 'login-callback') return;
    try {
      await _client.auth.getSessionFromUrl(uri);
      _authLinkVerified = true;
      notifyListeners();
    } on AuthException catch (error) {
      _syncError = _authErrorMessage(error);
      notifyListeners();
    } catch (_) {
      _syncError = AppStrings.accountConnectionFailed;
      notifyListeners();
    }
  }

  Future<bool> signUpWithPassword(String email, String password) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: _emailRedirectTo,
      );
      return response.session != null;
    } catch (error) {
      throw AuthSyncException(_authErrorMessage(error));
    }
  }

  Future<void> sendEmailOtp(String email) async {
    try {
      await _client.auth.signInWithOtp(
        email: email.trim(),
        shouldCreateUser: true,
        emailRedirectTo: _emailRedirectTo,
      );
    } catch (error) {
      throw AuthSyncException(_authErrorMessage(error));
    }
  }

  Future<void> verifyEmailOtp(String email, String token) async {
    try {
      await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.email,
      );
    } catch (error) {
      throw AuthSyncException(_authErrorMessage(error));
    }
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
      _hasSynced = false;
      _syncError = null;
      notifyListeners();
    } catch (_) {
      throw const AuthSyncException(AppStrings.accountSignOutFailed);
    }
  }

  Future<void> enqueueTicketUpsert(TicketModel ticket) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    await _queueOperation({
      'operationId': '${DateTime.now().microsecondsSinceEpoch}-${ticket.id}',
      'operation': 'upsert',
      'userId': userId,
      'localTicketId': ticket.id,
      'ticket': ticket.toJson(),
    });
    unawaited(_flushOutbox().catchError((Object _) {}));
  }

  Future<void> enqueueTicketDelete(String ticketId) async {
    _deletedTicketIds.add(ticketId);
    await _persistDeletedTicketIds();
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    await _queueOperation({
      'operationId': '${DateTime.now().microsecondsSinceEpoch}-$ticketId',
      'operation': 'delete',
      'userId': userId,
      'localTicketId': ticketId,
    });
    unawaited(_flushOutbox().catchError((Object _) {}));
  }

  Future<void> syncNow() {
    final activeTask = _syncTask;
    if (activeTask != null) return activeTask;
    final task = _performSync();
    _syncTask = task;
    return task.whenComplete(() {
      if (identical(_syncTask, task)) _syncTask = null;
    });
  }

  Future<void> _syncAfterAuthentication() async {
    try {
      await syncNow();
    } on AuthSyncException {
      // The account screen exposes the localized sync state for a manual retry.
    } catch (_) {
      // A cloud failure must not take down the local ticket interface.
    }
  }

  Future<void> _performSync() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthSyncException(AppStrings.accountRequired);
    }

    _isSyncing = true;
    _syncError = null;
    notifyListeners();
    try {
      await _flushOutbox(userId: user.id, throwOnError: true);
      await _flushPreferredLanguage(user.id);
      for (final id in _deletedTicketIds) {
        await _client.from('user_ticket_deletions').upsert({
          'user_id': user.id,
          'local_ticket_id': id,
          'deleted_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id,local_ticket_id');
      }
      final tombstones = await _client
          .from('user_ticket_deletions')
          .select('local_ticket_id')
          .eq('user_id', user.id);
      final deletedIds = tombstones
          .map((row) => row['local_ticket_id']?.toString())
          .whereType<String>()
          .toSet();
      _deletedTicketIds.addAll(deletedIds);
      for (final id in deletedIds) {
        await _localRepository.deleteTicketFromSync(id);
        _ticketOwners.remove(id);
      }
      await _persistDeletedTicketIds();
      final localTickets = _localRepository.currentTickets;
      final accountTickets = localTickets
          .where((ticket) =>
              !_deletedTicketIds.contains(ticket.id) &&
              ((_ticketOwners[ticket.id] == null &&
                      _canMergeUnownedLocalTickets) ||
                  _ticketOwners[ticket.id] == user.id))
          .toList(growable: false);
      if (accountTickets.isNotEmpty) {
        await _client.from('user_tickets').upsert(
              accountTickets
                  .map((ticket) => _remoteRecord(user.id, ticket))
                  .toList(),
              onConflict: 'user_id,local_ticket_id',
            );
        for (final ticket in accountTickets) {
          _ticketOwners[ticket.id] = user.id;
        }
        await _persistTicketOwners();
      }

      final remoteRows = await _client
          .from('user_tickets')
          .select('local_ticket_id,ticket_json')
          .eq('user_id', user.id);
      for (final row in remoteRows) {
        final ticketJson = row['ticket_json'];
        if (ticketJson is! Map<String, dynamic>) continue;
        try {
          final ticket = TicketModel.fromJson(ticketJson);
          if (row['local_ticket_id'] == ticket.id) {
            await _localRepository.saveTicketFromSync(ticket);
            _ticketOwners[ticket.id] = user.id;
          }
        } catch (_) {
          // Ignore malformed legacy records without interrupting other tickets.
        }
      }
      await _persistTicketOwners();
      _hasSynced = true;
    } catch (error) {
      _syncError = _authErrorMessage(error);
      throw AuthSyncException(_syncError!);
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _flushOutbox({String? userId, bool throwOnError = false}) async {
    final currentUserId = userId ?? _client.auth.currentUser?.id;
    if (currentUserId == null || _outbox.isEmpty) return;
    final pending = _outbox
        .where((entry) => entry['userId'] == currentUserId)
        .toList(growable: false);
    for (final operation in pending) {
      try {
        if (operation['operation'] == 'delete') {
          await _client.from('user_ticket_deletions').upsert({
            'user_id': currentUserId,
            'local_ticket_id': operation['localTicketId'] as String,
            'deleted_at': DateTime.now().toUtc().toIso8601String(),
          }, onConflict: 'user_id,local_ticket_id');
          await _client
              .from('user_tickets')
              .delete()
              .eq('user_id', currentUserId)
              .eq('local_ticket_id', operation['localTicketId'] as String);
          _ticketOwners.remove(operation['localTicketId'] as String);
          _deletedTicketIds.add(operation['localTicketId'] as String);
          await _persistDeletedTicketIds();
        } else {
          final json = operation['ticket'];
          if (json is! Map<String, dynamic>) continue;
          final ticket = TicketModel.fromJson(json);
          await _client.from('user_tickets').upsert(
                _remoteRecord(currentUserId, ticket),
                onConflict: 'user_id,local_ticket_id',
              );
          await _client
              .from('user_ticket_deletions')
              .delete()
              .eq('user_id', currentUserId)
              .eq('local_ticket_id', ticket.id);
          _deletedTicketIds.remove(ticket.id);
          await _persistDeletedTicketIds();
          _ticketOwners[ticket.id] = currentUserId;
        }
        await _persistTicketOwners();
        await _removeOutboxOperation(operation['operationId'] as String);
        _syncError = null;
        notifyListeners();
      } catch (error) {
        _syncError = _authErrorMessage(error);
        notifyListeners();
        if (throwOnError) {
          throw AuthSyncException(_syncError!);
        }
        break;
      }
    }
  }

  Map<String, dynamic> _remoteRecord(String userId, TicketModel ticket) => {
        'user_id': userId,
        'local_ticket_id': ticket.id,
        'ticket_json': ticket.toJson(),
        'departure_time': ticket.departureTime.toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  Future<void> _queueOperation(Map<String, dynamic> operation) async {
    _outbox.removeWhere((entry) =>
        entry['userId'] == operation['userId'] &&
        entry['localTicketId'] == operation['localTicketId']);
    _outbox.add(operation);
    _outboxWrite = _outboxWrite.catchError((Object _) {}).then((_) async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_outboxKey, jsonEncode(_outbox));
    });
    await _outboxWrite;
  }

  Future<void> _removeOutboxOperation(String operationId) async {
    _outbox.removeWhere((entry) => entry['operationId'] == operationId);
    _outboxWrite = _outboxWrite.catchError((Object _) {}).then((_) async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_outboxKey, jsonEncode(_outbox));
    });
    await _outboxWrite;
  }

  Future<void> _persistTicketOwners() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_ticketOwnersKey, jsonEncode(_ticketOwners));
  }

  Future<void> _flushPreferredLanguage(String userId) async {
    final preferences = await SharedPreferences.getInstance();
    final pending = preferences.getString(_pendingLanguageKey);
    if (pending == null) {
      final remoteRows = await _client
          .from('user_preferences')
          .select('preferred_language')
          .eq('user_id', userId)
          .limit(1);
      final remoteLanguage = remoteRows.isEmpty
          ? null
          : remoteRows.first['preferred_language']?.toString();
      if (remoteLanguage != null &&
          const {'system', 'gl', 'es', 'ca', 'eu', 'pt'}
              .contains(remoteLanguage)) {
        await _settingsService.updateSettings(
            preferredLanguage: remoteLanguage);
        return;
      }
    }
    final language = pending ?? _settingsService.preferredLanguage;
    await _client.from('user_preferences').upsert({
      'user_id': userId,
      'preferred_language': language,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');
    try {
      await _client.auth.updateUser(UserAttributes(data: {
        'preferred_language': language,
      }));
    } catch (_) {
      // The preferences table remains the authoritative cross-device value.
    }
    if (pending != null) await preferences.remove(_pendingLanguageKey);
  }

  Future<void> _persistDeletedTicketIds() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
        _deletedTicketIdsKey, _deletedTicketIds.toList());
  }

  String _authErrorMessage(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('invalid login credentials') ||
        message.contains('invalid email or password')) {
      return AppStrings.accountAuthInvalidCredentials;
    }
    if (message.contains('email not confirmed')) {
      return AppStrings.accountEmailNotConfirmed;
    }
    if (message.contains('already registered') ||
        message.contains('user already exists')) {
      return AppStrings.accountEmailAlreadyRegistered;
    }
    if (message.contains('password should be at least') ||
        message.contains('weak_password')) {
      return AppStrings.accountPasswordTooShort;
    }
    if (message.contains('invalid') && message.contains('token')) {
      return AppStrings.accountInvalidCode;
    }
    if (message.contains('rate limit') || message.contains('too many')) {
      return AppStrings.accountRateLimited;
    }
    if (error is AuthException) return AppStrings.accountAuthRequestFailed;
    if (error is PostgrestException) return AppStrings.accountSyncFailed;
    return AppStrings.accountConnectionFailed;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_authSubscription?.cancel());
    unawaited(_appLinkSubscription?.cancel());
    super.dispose();
  }
}
