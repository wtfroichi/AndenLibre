import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/station_coordinates.dart';
import '../../core/theme/operator_themes.dart';
import '../../core/widgets/liquid_glass_container.dart';
import '../../l10n/app_localizations.dart';
import '../../models/ticket_model.dart';
import '../../services/ticket_repository.dart';

class TravelStatsScreen extends StatelessWidget {
  final TicketRepository repository;

  const TravelStatsScreen({super.key, required this.repository});

  double _distance(TicketModel ticket) {
    final from = stationCoordinatesByCode[ticket.originCode];
    final to = stationCoordinatesByCode[ticket.destinationCode];
    if (from == null || to == null) return 0;
    const radius = 6371.0;
    final dLat = (to.latitude - from.latitude) * math.pi / 180;
    final dLon = (to.longitude - from.longitude) * math.pi / 180;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(from.latitude * math.pi / 180) *
            math.cos(to.latitude * math.pi / 180) *
            math.pow(math.sin(dLon / 2), 2);
    return radius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ValueListenableBuilder<List<TicketModel>>(
      valueListenable: repository.ticketsListenable,
      builder: (context, tickets, _) {
        final km =
            tickets.fold<double>(0, (sum, ticket) => sum + _distance(ticket));
        final minutes = tickets.fold<int>(
            0, (sum, ticket) => sum + ticket.travelDuration.inMinutes);
        final stations = tickets
            .expand((ticket) => [ticket.originCode, ticket.destinationCode])
            .where((code) => code.isNotEmpty)
            .toSet();
        final routes = <String, int>{};
        for (final ticket in tickets) {
          final key = '${ticket.origin} → ${ticket.destination}';
          routes[key] = (routes[key] ?? 0) + 1;
        }
        final points = <List<LatLng>>[];
        for (final ticket in tickets) {
          final from = stationCoordinatesByCode[ticket.originCode];
          final to = stationCoordinatesByCode[ticket.destinationCode];
          if (from != null && to != null) {
            points.add([
              LatLng(from.latitude, from.longitude),
              LatLng(to.latitude, to.longitude)
            ]);
          }
        }
        final markers = <Marker>[];
        for (final route in points) {
          for (final point in route) {
            if (!markers.any((marker) => marker.point == point)) {
              markers.add(Marker(
                  point: point,
                  width: 12,
                  height: 12,
                  child: const Icon(Icons.circle,
                      size: 9, color: Color(0xFF009B77))));
            }
          }
        }
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              Text(l10n.statsTitle,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 14),
              Wrap(spacing: 10, runSpacing: 10, children: [
                _metric(context, l10n.statsTrips, '${tickets.length}'),
                _metric(context, l10n.statsDistance, '${km.round()} km'),
                _metric(context, l10n.statsHours,
                    '${minutes ~/ 60}h ${minutes % 60}m'),
                _metric(context, l10n.statsStations, '${stations.length}'),
              ]),
              const SizedBox(height: 14),
              if (points.isNotEmpty)
                SizedBox(
                  height: 210,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: FlutterMap(
                      options: const MapOptions(
                          initialCenter: LatLng(40.2, -3.7), initialZoom: 4.5),
                      children: [
                        TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.rprieto.andenlibre'),
                        PolylineLayer(polylines: [
                          for (final route in points)
                            Polyline(
                                points: route,
                                color: const Color(0xFF009B77),
                                strokeWidth: 3)
                        ]),
                        MarkerLayer(markers: markers),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              LiquidGlassContainer(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.statsRoutes,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      for (final entry in (routes.entries.toList()
                            ..sort((a, b) => b.value.compareTo(a.value)))
                          .take(5))
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(children: [
                              Expanded(child: Text(entry.key)),
                              Text('${entry.value}')
                            ]))
                    ]),
              ),
              const SizedBox(height: 12),
              LiquidGlassContainer(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Servizos',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      for (final entry in _operators(tickets).entries)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(children: [
                              Icon(Icons.train,
                                  color: OperatorThemes
                                      .registry[entry.key]?.primary),
                              const SizedBox(width: 8),
                              Expanded(child: Text(entry.key.name)),
                              Text('${entry.value}')
                            ]))
                    ]),
              ),
            ],
          ),
        );
      },
    );
  }

  Map<RailOperator, int> _operators(List<TicketModel> tickets) {
    final result = <RailOperator, int>{};
    for (final ticket in tickets) {
      result[ticket.operator] = (result[ticket.operator] ?? 0) + 1;
    }
    return result;
  }

  Widget _metric(BuildContext context, String label, String value) => SizedBox(
        width: (MediaQuery.sizeOf(context).width - 42) / 2,
        child: LiquidGlassContainer(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      );
}
