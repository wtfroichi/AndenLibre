import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants/app_strings.dart';
import '../models/ticket_model.dart';
import 'ticket_repository.dart';

class TicketReminderService {
  static const String _channelId = 'ticket_reminders';
  static const List<Duration> _reminderLeads = [
    Duration(hours: 24),
    Duration(hours: 2),
  ];

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final TicketRepository ticketRepository;
  bool _initialized = false;
  bool _enabled = false;
  bool _syncing = false;
  bool _syncAgain = false;

  TicketReminderService({required this.ticketRepository});

  Future<void> init({required bool enabled}) async {
    _enabled = enabled;
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.windows) {
      return;
    }
    try {
      tz_data.initializeTimeZones();
      try {
        final timezone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(timezone.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('UTC'));
      }
      await _notifications.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          macOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _initialized = true;
      ticketRepository.ticketsListenable.addListener(_onTicketsChanged);
      await _syncReminders();
    } catch (_) {
      _initialized = false;
      _enabled = false;
    }
  }

  Future<bool> setEnabled(bool enabled) async {
    if (!_initialized && enabled) await init(enabled: true);
    if (!_initialized) return false;
    if (enabled) {
      _enabled = false;
      final granted = await _requestPermission();
      if (!granted) {
        await _cancelAllTicketReminders();
        return false;
      }
    }
    _enabled = enabled;
    if (enabled) {
      await _syncReminders();
    } else {
      while (_syncing) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      _syncAgain = false;
      await _cancelAllTicketReminders();
    }
    return true;
  }

  void dispose() {
    ticketRepository.ticketsListenable.removeListener(_onTicketsChanged);
  }

  void _onTicketsChanged() => unawaited(_syncReminders());

  Future<bool> _requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _notifications
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _notifications
              .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, sound: true, badge: false) ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      return await _notifications
              .resolvePlatformSpecificImplementation<
                  MacOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, sound: true, badge: false) ??
          false;
    }
    return false;
  }

  Future<void> _syncReminders() async {
    if (!_initialized || !_enabled) return;
    if (_syncing) {
      _syncAgain = true;
      return;
    }
    _syncing = true;
    try {
      await _cancelAllTicketReminders();
      final now = DateTime.now();
      final upcoming = ticketRepository.currentTickets
          .where((ticket) => ticket.departureTime.isAfter(now))
          .toList()
        ..sort((a, b) => a.departureTime.compareTo(b.departureTime));
      // iOS limits an app to 64 pending local notifications.
      for (final ticket in upcoming.take(30)) {
        await _scheduleTicket(ticket, now);
      }
    } catch (_) {
      // Reminders must never prevent users from opening or saving tickets.
    } finally {
      _syncing = false;
      if (_syncAgain) {
        _syncAgain = false;
        unawaited(_syncReminders());
      }
    }
  }

  Future<void> _scheduleTicket(TicketModel ticket, DateTime now) async {
    for (var index = 0; index < _reminderLeads.length; index++) {
      final scheduled = ticket.departureTime.subtract(_reminderLeads[index]);
      if (!scheduled.isAfter(now)) continue;
      await _notifications.zonedSchedule(
        _notificationId(ticket.id, index),
        AppStrings.ticketReminderNotificationTitle,
        AppStrings.ticketReminderNotificationBody(
          ticket.origin,
          ticket.destination,
          _formatTime(ticket.departureTime),
        ),
        tz.TZDateTime.from(scheduled, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Recordatorios de viaxe',
            channelDescription: 'Avisos antes da saída dos teus trens.',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'andenlibre-ticket:${ticket.id}',
      );
    }
  }

  Future<void> _cancelAllTicketReminders() async {
    final pending = await _notifications.pendingNotificationRequests();
    for (final request in pending) {
      if (request.payload?.startsWith('andenlibre-ticket:') ?? false) {
        await _notifications.cancel(request.id);
      }
    }
  }

  static int _notificationId(String ticketId, int reminderIndex) {
    var hash = 0x811c9dc5;
    for (final unit in ticketId.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return (hash * 2 + reminderIndex) & 0x7fffffff;
  }

  static String _formatTime(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}
