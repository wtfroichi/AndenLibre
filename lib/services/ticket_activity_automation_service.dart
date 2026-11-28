import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/adif_stations.dart';
import '../core/constants/station_coordinates.dart';
import '../models/ticket_model.dart';
import 'live_activity_service.dart';
import 'settings_service.dart';
import 'ticket_repository.dart';

class TicketActivityAutomationService with WidgetsBindingObserver {
  static const String _automaticTicketIdKey = 'automatic_live_ticket_id';
  static const String _arrivedTicketIdKey = 'automatic_live_arrived_ticket_id';
  static const String _lastLocationCheckPrefix =
      'automatic_live_location_check_';
  static const Duration _activityLeadTime = Duration(hours: 1);
  static const Duration _locationInterval = Duration(minutes: 15);
  static const double _destinationRadiusMeters = 200;

  final TicketRepository ticketRepository;
  final SettingsService settingsService;
  Timer? _timer;
  bool _isChecking = false;
  bool _isDisposed = false;

  TicketActivityAutomationService({
    required this.ticketRepository,
    required this.settingsService,
  });

  void start() {
    if (!LiveActivityService.supportsLiveActivities || _timer != null) return;
    WidgetsBinding.instance.addObserver(this);
    ticketRepository.ticketsListenable.addListener(_onTicketsChanged);
    settingsService.addListener(_onSettingsChanged);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      unawaited(_evaluate());
    });
    unawaited(_evaluate());
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
    ticketRepository.ticketsListenable.removeListener(_onTicketsChanged);
    settingsService.removeListener(_onSettingsChanged);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_evaluate());
  }

  void _onTicketsChanged() => unawaited(_evaluate());
  void _onSettingsChanged() => unawaited(_evaluate());

  Future<void> _evaluate() async {
    if (_isDisposed ||
        _isChecking ||
        !LiveActivityService.supportsLiveActivities) {
      return;
    }
    _isChecking = true;
    try {
      final activityService = LiveActivityService.instance;
      await activityService.init();
      final prefs = await SharedPreferences.getInstance();
      final automaticTicketId = prefs.getString(_automaticTicketIdKey);
      final activeTicketId = activityService.activeTicketId;

      if (!settingsService.liveActivitiesEnabled) {
        if (automaticTicketId != null && activeTicketId == automaticTicketId) {
          await activityService.endActivity();
        }
        await prefs.remove(_automaticTicketIdKey);
        return;
      }

      final now = DateTime.now();
      final tickets = ticketRepository.currentTickets;
      TicketModel? currentAutomaticTicket;
      for (final ticket in tickets) {
        if (ticket.id == automaticTicketId) {
          currentAutomaticTicket = ticket;
          break;
        }
      }

      if (automaticTicketId != null && currentAutomaticTicket != null) {
        if (!now.isBefore(currentAutomaticTicket.arrivalTime)) {
          if (activeTicketId == automaticTicketId) {
            await activityService.endActivity();
          }
          await prefs.remove(_automaticTicketIdKey);
          return;
        }
        if (activeTicketId == automaticTicketId) {
          await _checkDestination(currentAutomaticTicket, now, prefs);
          return;
        }
      } else if (automaticTicketId != null) {
        if (activeTicketId == automaticTicketId) {
          await activityService.endActivity();
        }
        await prefs.remove(_automaticTicketIdKey);
      }

      final eligibleTickets = tickets.where((ticket) {
        final start = ticket.departureTime.subtract(_activityLeadTime);
        return !now.isBefore(start) &&
            now.isBefore(ticket.arrivalTime) &&
            prefs.getString(_arrivedTicketIdKey) != ticket.id;
      }).toList()
        ..sort((a, b) => a.departureTime.compareTo(b.departureTime));
      if (eligibleTickets.isEmpty) return;

      final ticket = eligibleTickets.first;
      if (await activityService.isAutomaticActivitySuppressed(ticket.id)) {
        return;
      }
      if (activeTicketId != null && activeTicketId != automaticTicketId) {
        return;
      }

      await activityService.startOrUpdateActivity(ticket);
      await prefs.setString(_automaticTicketIdKey, ticket.id);
      if (!now.isBefore(ticket.departureTime)) {
        await _checkDestination(ticket, now, prefs);
      }
    } catch (_) {
      // Keep local tickets usable if permissions or native activity APIs fail.
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _checkDestination(
    TicketModel ticket,
    DateTime now,
    SharedPreferences prefs,
  ) async {
    if (now.isBefore(ticket.departureTime) ||
        !now.isBefore(ticket.arrivalTime)) {
      return;
    }
    final destinationCode =
        AdifStations.byCode(ticket.destinationCode)?.adifCode ??
            ticket.destinationCode;
    final coordinates = stationCoordinatesByCode[destinationCode];
    if (coordinates == null) return;

    final key = '$_lastLocationCheckPrefix${ticket.id}';
    final previousCheck = prefs.getInt(key);
    if (previousCheck != null &&
        now.difference(DateTime.fromMillisecondsSinceEpoch(previousCheck)) <
            _locationInterval) {
      return;
    }
    await prefs.setInt(key, now.millisecondsSinceEpoch);

    if (!await Geolocator.isLocationServiceEnabled()) return;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever ||
        permission == LocationPermission.unableToDetermine) {
      return;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 20),
      ),
    );
    final distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      coordinates.latitude,
      coordinates.longitude,
    );
    if (distance <= _destinationRadiusMeters) {
      await LiveActivityService.instance.endActivity();
      await prefs.remove(_automaticTicketIdKey);
      await prefs.setString(_arrivedTicketIdKey, ticket.id);
    } else {
      await LiveActivityService.instance.startOrUpdateActivity(ticket);
    }
  }
}
